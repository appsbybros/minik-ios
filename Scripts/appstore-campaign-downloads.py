"""Downloads per App Store campaign link: one campaign per sales agent (docs/agents-referrals.md), read from Apple's
Analytics Reports API ("App Downloads Detailed", which has a Campaign column: the ct= value of the agent's link).

    python3 Scripts/appstore-campaign-downloads.py --app MinikPlus                  (the last 30 days)
    python3 Scripts/appstore-campaign-downloads.py --app MinikPlus --from 2027-01-01 --to 2027-01-31 --campaign dana
    python3 Scripts/appstore-campaign-downloads.py --app MinikPlus --request-reports [--dry-run]
    python3 Scripts/appstore-campaign-downloads.py --fixture Scripts/fixtures/appstore-campaign-downloads
    python3 Scripts/appstore-campaign-downloads.py --tsv report.tsv.gz              (a report downloaded by hand)

Apple makes the reports only after someone asked once (--request-reports, with an Admin key; the first reports come
a day or two later and then every day). A campaign shows only after 24 hours and from 5 first-time downloads; smaller
numbers are hidden by Apple. Without --request-reports the script only reads: GET requests to the analytics paths
below and the report files' download links. It never prints the key, the token or the download links.
--fixture and --tsv work offline with sample answers or a saved file and need no key.
Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY (the .p8 text) and PyJWT with cryptography for Apple.
"""
import argparse
import csv
import datetime
import gzip
import importlib.util
import io
import json
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HOST = "https://api.appstoreconnect.apple.com"
APPS = ("MinikPlus", "MinikPlusEnglish")
NO_CAMPAIGN = "(no campaign)"


class Refused(Exception):
    """A request this script must never send."""


READS = [
    r"/v1/apps",
    r"/v1/apps/[\w-]+/analyticsReportRequests",
    r"/v1/analyticsReportRequests/[\w-]+/reports",
    r"/v1/analyticsReports/[\w-]+/instances",
    r"/v1/analyticsReportInstances/[\w-]+/segments",
]
REQUEST_WRITE = "/v1/analyticsReportRequests"


def check_request(method, path, body=None, may_request=False):
    """Only the reads above, and with --request-reports the one ONGOING report request."""
    method = method.upper()
    bare = path.split("?", 1)[0]
    if not bare.startswith("/v1/") or "//" in bare or ".." in bare or "://" in path:
        raise Refused(f"{method} {path}: not a plain App Store Connect API path")
    if method == "GET" and any(re.fullmatch(pattern, bare) for pattern in READS):
        return
    if method == "POST" and bare == REQUEST_WRITE and may_request:
        data = (body or {}).get("data", {})
        if data.get("type") == "analyticsReportRequests" and data.get("attributes") == {"accessType": "ONGOING"}:
            return
    raise Refused(f"{method} {path}: this script only reads analytics reports")


def apple_transport():
    """The App Store Connect API with the key from the environment (appstore-iap.py's token and retries)."""
    spec = importlib.util.spec_from_file_location("appstore_iap", ROOT / "Scripts" / "appstore-iap.py")
    iap = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(iap)
    return iap.http_call


def apple_download(url):
    """A report file: a short-lived link Apple gives (no API token is sent with it)."""
    if not url.startswith("https://"):
        raise Refused("a report file link that is not https")
    with urllib.request.urlopen(urllib.request.Request(url), timeout=300) as response:
        return response.read()


class FixtureApi:
    """Answers from a folder: api.json maps request paths to answers; report files are named in their links."""

    def __init__(self, folder):
        self.folder = Path(folder)
        self.answers = json.loads((self.folder / "api.json").read_text(encoding="utf-8"))
        self.calls = []

    def __call__(self, method, path, body=None):
        self.calls.append((method, path, body))
        if method != "GET":
            return 201, {"data": {"type": "analyticsReportRequests", "id": "new-request"}}
        bare = path.split("?", 1)[0]
        for key in (path, bare):
            if key in self.answers:
                return 200, self.answers[key]
        return 404, {"errors": [{"detail": f"no fixture for {bare}"}]}

    def download(self, url):
        name = urllib.parse.urlparse(url).path.rsplit("/", 1)[-1]
        return (self.folder / name).read_bytes()


class Analytics:
    def __init__(self, transport, download, may_request=False, dry_run=False):
        self.transport, self.download, self.may_request, self.dry_run = transport, download, may_request, dry_run

    def send(self, method, path, body=None):
        check_request(method, path, body, may_request=self.may_request)
        status, payload = self.transport(method, path, body)
        if status >= 300 or status == 0:
            items = (payload or {}).get("errors", [])
            detail = "; ".join(item.get("detail") or item.get("title", "") for item in items) or f"HTTP {status}"
            raise SystemExit(f"App Store Connect refused {method} {path.split('?', 1)[0]}: {detail}")
        return payload

    def get_all(self, path):
        items = []
        while path:
            payload = self.send("GET", path)
            items += payload.get("data") or []
            following = (payload.get("links") or {}).get("next")
            path = following[len(HOST):] if following and following.startswith(HOST) else None
        return items

    def app_id(self, bundle_id):
        apps = self.get_all(f"/v1/apps?filter[bundleId]={urllib.parse.quote(bundle_id, safe='')}")
        matches = [app for app in apps if (app.get("attributes") or {}).get("bundleId") == bundle_id]
        if len(matches) != 1:
            raise SystemExit(f"App Store Connect has no app {bundle_id}")
        return matches[0]["id"]

    def ongoing_request(self, app_id):
        requests = self.get_all(f"/v1/apps/{app_id}/analyticsReportRequests?filter[accessType]=ONGOING")
        live = [r for r in requests if not (r.get("attributes") or {}).get("stoppedDueToInactivity")]
        return (live or requests or [None])[0]

    def request_reports(self, app_id):
        body = {"data": {"type": "analyticsReportRequests", "attributes": {"accessType": "ONGOING"},
                         "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}}
        if self.dry_run:
            check_request("POST", REQUEST_WRITE, body, may_request=self.may_request)
            print("dry run: would ask Apple to start the daily analytics reports (ONGOING)")
            return
        self.send("POST", REQUEST_WRITE, body)
        print("Asked Apple for the daily analytics reports. The first ones come in a day or two.")

    def downloads_report(self, request_id):
        # Every report of the request; the downloads report is found by its name ("App Downloads Detailed").
        reports = self.get_all(f"/v1/analyticsReportRequests/{request_id}/reports")
        named = [(report.get("attributes") or {}).get("name", "") for report in reports]
        for report, name in zip(reports, named):
            if re.search(r"download", name, re.I) and re.search(r"detail", name, re.I):
                return report["id"]
        raise SystemExit("Apple has no \"App Downloads Detailed\" report for this app yet (reports: "
                         + (", ".join(named) or "none") + ")")

    def rows(self, report_id, first, last):
        instances = self.get_all(f"/v1/analyticsReports/{report_id}/instances?filter[granularity]=DAILY")
        rows = []
        for instance in instances:
            day = (instance.get("attributes") or {}).get("processingDate", "")
            if day and not (first.isoformat() <= day <= (last + datetime.timedelta(days=2)).isoformat()):
                continue
            for segment in self.get_all(f"/v1/analyticsReportInstances/{instance['id']}/segments"):
                url = (segment.get("attributes") or {}).get("url")
                if url:
                    rows += parse_tsv(self.download(url))
        return rows


def parse_tsv(data):
    """The report file (gzip or plain), as dictionaries keyed by the lower-case column name."""
    if data[:2] == b"\x1f\x8b":
        data = gzip.decompress(data)
    text = data.decode("utf-8-sig")
    reader = csv.reader(io.StringIO(text), delimiter="\t")
    header = next(reader, None) or []
    names = [" ".join(column.split()).lower() for column in header]
    return [dict(zip(names, row)) for row in reader if row]


def column(row, *names):
    for name in names:
        if name in row:
            return row[name]
    return None


def campaign_totals(rows, first=None, last=None, campaign=None):
    """{campaign: {"first": n, "again": n, "other": n}}: first-time downloads, redownloads, everything else."""
    if rows and column(rows[0], "campaign") is None:
        raise SystemExit("this report has no Campaign column (use the App Downloads Detailed report)")
    totals = {}
    for row in rows:
        day = (column(row, "date") or "")[:10]
        if first and day and day < first.isoformat():
            continue
        if last and day and day > last.isoformat():
            continue
        name = (column(row, "campaign") or "").strip() or NO_CAMPAIGN
        if campaign and name.lower() != campaign.lower():
            continue
        try:
            count = int(float(column(row, "counts", "count", "total downloads") or 0))
        except ValueError:
            continue
        kind = (column(row, "download type") or "").lower()
        key = "first" if "first" in kind else "again" if "redownload" in kind else "other"
        totals.setdefault(name, {"first": 0, "again": 0, "other": 0})[key] += count
    return totals


def print_totals(totals, title):
    print(title)
    if not totals:
        print("  No downloads in these days (Apple shows a campaign only from 5 first-time downloads).")
        return
    width = max(len("Campaign"), *(len(name) for name in totals))
    print(f"  {'Campaign'.ljust(width)}  First-time  Redownloads  Other")
    ordered = sorted(totals.items(), key=lambda item: (item[0] == NO_CAMPAIGN, -item[1]["first"], item[0].lower()))
    for name, counts in ordered:
        print(f"  {name.ljust(width)}  {counts['first']:>10}  {counts['again']:>11}  {counts['other']:>5}")


def day(text):
    try:
        return datetime.date.fromisoformat(text)
    except ValueError:
        raise argparse.ArgumentTypeError(f"{text} is not a date like 2027-01-31")


def bundle_id(app):
    config = json.loads((ROOT / "appstore" / "subscriptions" / f"{app}.json").read_text(encoding="utf-8"))
    return config["bundleId"]


def main(argv=None):
    parser = argparse.ArgumentParser(description="Downloads per App Store campaign (one campaign per sales agent).")
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--app", choices=APPS)
    source.add_argument("--fixture", help="a folder of sample answers (offline)")
    source.add_argument("--tsv", help="a report file downloaded by hand (offline)")
    parser.add_argument("--from", dest="first", type=day, help="first day (default: 30 days ago)")
    parser.add_argument("--to", dest="last", type=day, help="last day (default: today)")
    parser.add_argument("--campaign", help="only this campaign (the agent id in ct=)")
    parser.add_argument("--request-reports", action="store_true",
                        help="ask Apple once to start the daily reports (needs an Admin key)")
    parser.add_argument("--dry-run", action="store_true", help="with --request-reports: say what would be sent")
    args = parser.parse_args(argv)
    last = args.last or datetime.date.today()
    first = args.first or last - datetime.timedelta(days=30)

    if args.tsv:
        rows = parse_tsv(Path(args.tsv).read_bytes())
        print_totals(campaign_totals(rows, first if args.first else None, last if args.last else None, args.campaign),
                     f"Downloads per campaign in {Path(args.tsv).name}")
        return 0

    if args.fixture:
        api = FixtureApi(args.fixture)
        transport, download, bundle = api, api.download, api.answers.get("bundleId", "com.appsbybros.minik.plus")
    else:
        transport, download, bundle = apple_transport(), apple_download, bundle_id(args.app)
    analytics = Analytics(transport, download, may_request=args.request_reports, dry_run=args.dry_run)
    app_id = analytics.app_id(bundle)
    request = analytics.ongoing_request(app_id)
    if args.request_reports:
        if request:
            print("Apple already makes the daily reports for this app: nothing to ask.")
        else:
            analytics.request_reports(app_id)
        return 0
    if not request:
        raise SystemExit("Apple makes no analytics reports for this app yet: run once with --request-reports "
                         "(an Admin key), then wait a day or two.")
    rows = analytics.rows(analytics.downloads_report(request["id"]), first, last)
    print_totals(campaign_totals(rows, first, last, args.campaign),
                 f"Downloads per campaign of {bundle}, {first.isoformat()} to {last.isoformat()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
