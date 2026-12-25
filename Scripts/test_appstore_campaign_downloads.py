"""Offline tests of Scripts/appstore-campaign-downloads.py:  python Scripts/test_appstore_campaign_downloads.py

Only the sample answers in Scripts/fixtures/appstore-campaign-downloads: no key, no network.
"""
import contextlib
import datetime
import importlib.util
import io
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("appstore_campaign_downloads", HERE / "appstore-campaign-downloads.py")
cd = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cd)
FIXTURE = HERE / "fixtures" / "appstore-campaign-downloads"


def run(*args):
    out = io.StringIO()
    with contextlib.redirect_stdout(out):
        code = cd.main(list(args))
    return code, out.getvalue()


class GuardTests(unittest.TestCase):
    def test_only_the_analytics_reads_are_allowed(self):
        for path in ("/v1/apps?filter[bundleId]=x", "/v1/apps/1/analyticsReportRequests?filter[accessType]=ONGOING",
                     "/v1/analyticsReportRequests/r/reports", "/v1/analyticsReports/r/instances?filter[granularity]=DAILY",
                     "/v1/analyticsReportInstances/i/segments"):
            cd.check_request("GET", path)
        for method, path in (("GET", "/v1/apps/1/appStoreVersions"), ("GET", "/v1/salesReports"),
                             ("DELETE", "/v1/analyticsReportRequests/r"), ("PATCH", "/v1/apps/1"),
                             ("GET", "https://evil.example/v1/apps"), ("GET", "/v1/apps/../users")):
            with self.assertRaises(cd.Refused, msg=f"{method} {path}"):
                cd.check_request(method, path)

    def test_the_report_request_needs_the_option_and_is_only_the_ongoing_one(self):
        body = {"data": {"type": "analyticsReportRequests", "attributes": {"accessType": "ONGOING"},
                         "relationships": {"app": {"data": {"type": "apps", "id": "1"}}}}}
        with self.assertRaises(cd.Refused):
            cd.check_request("POST", "/v1/analyticsReportRequests", body)
        cd.check_request("POST", "/v1/analyticsReportRequests", body, may_request=True)
        snapshot = {"data": {"type": "analyticsReportRequests", "attributes": {"accessType": "ONE_TIME_SNAPSHOT"}}}
        with self.assertRaises(cd.Refused):
            cd.check_request("POST", "/v1/analyticsReportRequests", snapshot, may_request=True)


class ReportTests(unittest.TestCase):
    def test_downloads_per_campaign_from_the_sample_answers(self):
        api = cd.FixtureApi(FIXTURE)
        analytics = cd.Analytics(api, api.download)
        app_id = analytics.app_id("com.appsbybros.minik.plus")
        request = analytics.ongoing_request(app_id)
        report = analytics.downloads_report(request["id"])
        self.assertEqual(report, "report-detailed", "the detailed report, found on the second page")
        first, last = datetime.date(2027, 1, 1), datetime.date(2027, 1, 6)
        totals = cd.campaign_totals(analytics.rows(report, first, last), first, last)
        self.assertEqual(totals["dana"], {"first": 14, "again": 1, "other": 0})
        self.assertEqual(totals["yossi"], {"first": 6, "again": 0, "other": 1})
        self.assertEqual(totals[cd.NO_CAMPAIGN], {"first": 40, "again": 0, "other": 12})
        self.assertTrue(all(method == "GET" for method, _, _ in api.calls))
        self.assertFalse(any("old" in path for _, path, _ in api.calls), "an instance outside the days is not read")

    def test_the_printout_names_each_campaign_and_never_a_link_or_key(self):
        code, out = run("--fixture", str(FIXTURE), "--from", "2027-01-01", "--to", "2027-01-06")
        self.assertEqual(code, 0)
        lines = out.splitlines()
        self.assertIn("dana", lines[2])
        self.assertIn("14", lines[2])
        self.assertTrue(lines[-1].strip().startswith(cd.NO_CAMPAIGN), "organic downloads last")
        for secret in ("https://", "fixture.invalid", "Bearer", "ASC_"):
            self.assertNotIn(secret, out)

    def test_one_campaign_and_a_saved_file(self):
        code, out = run("--fixture", str(FIXTURE), "--from", "2027-01-01", "--to", "2027-01-06", "--campaign", "Yossi")
        self.assertEqual(code, 0)
        self.assertIn("yossi", out)
        self.assertNotIn("dana", out)
        code, out = run("--tsv", str(FIXTURE / "day-2.tsv.gz"))
        self.assertEqual(code, 0)
        self.assertIn("yossi", out)

    def test_a_report_without_a_campaign_column_is_refused(self):
        rows = cd.parse_tsv(b"Date\tDownload Type\tCounts\n2027-01-04\tFirst-time Download\t3\n")
        with self.assertRaises(SystemExit):
            cd.campaign_totals(rows)

    def test_the_report_request_is_sent_only_when_none_exists(self):
        code, out = run("--fixture", str(FIXTURE), "--request-reports")
        self.assertEqual(code, 0)
        self.assertIn("already", out)

        class NoRequest(cd.FixtureApi):
            def __call__(self, method, path, body=None):
                if path.startswith("/v1/apps/6700000001/analyticsReportRequests"):
                    self.calls.append((method, path, body))
                    return 200, {"data": []}
                return super().__call__(method, path, body)

        api = NoRequest(FIXTURE)
        analytics = cd.Analytics(api, api.download, may_request=True, dry_run=True)
        with contextlib.redirect_stdout(io.StringIO()):
            analytics.request_reports("6700000001")
        self.assertFalse(any(method == "POST" for method, _, _ in api.calls), "a dry run sends nothing")
        analytics = cd.Analytics(api, api.download, may_request=True)
        with contextlib.redirect_stdout(io.StringIO()):
            analytics.request_reports("6700000001")
        self.assertEqual([path for method, path, _ in api.calls if method == "POST"], ["/v1/analyticsReportRequests"])


if __name__ == "__main__":
    unittest.main()
