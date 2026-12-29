"""Offline tests of Scripts/appstore-submit.py against a fake App Store Connect (no key, no network).

    python3 Scripts/test_appstore_submit.py

The case of 22 November 2026: Minik Plus 1.8.0 waited for review with its two purchases "In Review"; the
withdraw-and-resend left them out, and the version went to review without them.
"""
import importlib.util
import io
import re
import time
import unittest
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("appstore_submit", ROOT / "Scripts" / "appstore-submit.py")
submit = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(submit)


class FakeConnect:
    """Just enough of App Store Connect for run(): one app, one version, builds, purchases, submissions."""

    def __init__(self, version_state, attached, iaps, submissions, return_delay=3, first_purchase=False, held=0):
        self.version_state = version_state
        self.attached = attached
        self.iaps = dict(iaps)            # productId -> state
        self.submissions = dict(submissions)  # id -> state
        self.items = {sid: (["version"] if state != "READY_FOR_REVIEW" else []) for sid, state in submissions.items()}
        self.return_delay = return_delay  # polls until withdrawn purchases are Ready to Submit again
        self.pending_return = None
        self.withdrawn = set()            # purchases that were in the cancelled review
        self.first_purchase = first_purchase  # Apple refuses /inAppPurchaseSubmissions ("no pending version")
        self.held = held                  # times the cancelled submission still holds the version
        self.iap_items = {}               # submission id -> purchase ids added as purchase versions
        self.hide_items = False           # Apple's item list does not show which version an item holds
        self.version_string = "1.8.0"
        self.log = []

    def iap_list(self):
        if self.pending_return is not None:
            self.pending_return -= 1
            if self.pending_return <= 0:
                for pid in self.withdrawn:
                    self.iaps[pid] = "READY_TO_SUBMIT"
                self.pending_return = None
        return [{"id": "iap-" + pid, "attributes": {"productId": pid, "state": state}} for pid, state in self.iaps.items()]

    def __call__(self, method, path, body=None):
        self.log.append((method, path))
        if method == "GET":
            if path.startswith("/apps?"):
                return 200, {"data": [{"id": "app1", "attributes": {"bundleId": "com.appsbybros.minik.plus"}}]}
            if "/appStoreVersions?" in path:
                return 200, {"data": [{"id": "v1", "attributes": {"versionString": self.version_string, "appStoreState": self.version_state}}]}
            if path.startswith("/builds?"):
                return 200, {"data": [
                    {"id": "b2", "attributes": {"version": "2241", "processingState": "VALID", "expired": False,
                                                "uploadedDate": "2026-11-29", "usesNonExemptEncryption": False}},
                    {"id": "b1", "attributes": {"version": "2211", "processingState": "VALID", "expired": False,
                                                "uploadedDate": "2026-11-22", "usesNonExemptEncryption": False}}]}
            if path == "/appStoreVersions/v1/build":
                return 200, {"data": {"id": self.attached, "attributes": {"version": {"b1": "2211", "b2": "2241"}[self.attached]}}}
            if path == "/appStoreVersions/v1":
                return 200, {"data": {"attributes": {"appStoreState": self.version_state}}}
            if "/inAppPurchasesV2" in path:
                return 200, {"data": self.iap_list()}
            if path.startswith("/reviewSubmissions?"):
                return 200, {"data": [{"id": sid, "attributes": {"state": state}} for sid, state in self.submissions.items()]}
            match = re.match(r"/v2/inAppPurchases/iap-(\w+)/versions", path)
            if match:
                return 200, {"data": [{"id": "ver-" + match.group(1), "attributes": {"state": "PREPARE_FOR_SUBMISSION"}}]}
            match = re.match(r"/reviewSubmissions/(\w+)/items", path)
            if match:
                items = [] if self.hide_items else self.items.get(match.group(1), [])
                return 200, {"data": [{"relationships": {"appStoreVersion": {"data": {"id": "v1"}}}} for _ in items]}
        if method == "PATCH" and path.startswith("/reviewSubmissions/"):
            sid = path.rsplit("/", 1)[1]
            attributes = body["data"]["attributes"]
            if attributes.get("canceled"):
                self.submissions[sid] = "COMPLETE"
                self.version_state = "DEVELOPER_REJECTED"
                self.pending_return = self.return_delay
                self.withdrawn = {pid for pid, state in self.iaps.items() if state in ("WAITING_FOR_REVIEW", "IN_REVIEW")}
                return 200, {"data": {"attributes": {"state": "CANCELING"}}}
            if attributes.get("submitted"):
                self.submissions[sid] = "WAITING_FOR_REVIEW"
                self.version_state = "WAITING_FOR_REVIEW"
                for pid in self.iap_items.get(sid, []):
                    self.iaps[pid] = "WAITING_FOR_REVIEW"
                return 200, {"data": {"attributes": {"state": "WAITING_FOR_REVIEW"}}}
        if method == "PATCH" and path == "/appStoreVersions/v1":
            if self.version_state not in submit.EDITABLE:
                return 409, {"errors": [{"code": "STATE_ERROR", "detail": "the version is in review"}]}
            self.version_string = body["data"]["attributes"]["versionString"]
            return 200, {"data": {"id": "v1", "attributes": {"versionString": self.version_string}}}
        if method == "PATCH" and path == "/appStoreVersions/v1/relationships/build":
            self.attached = body["data"]["id"]
            return 204, {}
        if method == "POST" and path == "/reviewSubmissions":
            self.submissions["new"] = "READY_FOR_REVIEW"
            self.items["new"] = []
            return 201, {"data": {"id": "new", "attributes": {"state": "READY_FOR_REVIEW"}}}
        if method == "POST" and path == "/reviewSubmissionItems":
            relationships = body["data"]["relationships"]
            sid = relationships["reviewSubmission"]["data"]["id"]
            if "inAppPurchaseVersion" in relationships:
                pid = relationships["inAppPurchaseVersion"]["data"]["id"][len("ver-"):]
                self.iap_items.setdefault(sid, []).append(pid)
                return 201, {}
            if self.held > 0:
                self.held -= 1
                return 409, {"errors": [{"code": "STATE_ERROR.ENTITY_STATE_INVALID", "meta": {"associatedErrors": {
                    "/appStoreVersions/v1": [{"code": "STATE_ERROR.ITEM_PART_OF_ANOTHER_SUBMISSION"}]}}}]}
            if "version" in self.items[sid] and self.hide_items:
                return 409, {"errors": [{"code": "ENTITY_ERROR", "detail":
                    "appStoreVersion with id v1 was already added to this reviewSubmission."}]}
            self.items[sid].append("version")
            return 201, {}
        if method == "POST" and path == "/inAppPurchaseSubmissions":
            pid = body["data"]["relationships"]["inAppPurchaseV2"]["data"]["id"][len("iap-"):]
            if self.first_purchase:
                return 409, {"errors": [{"code": "ENTITY_ERROR.RELATIONSHIP.INVALID",
                                         "detail": f"InAppPurchase {pid} has no pending version for submission"}]}
            if self.iaps.get(pid) != "READY_TO_SUBMIT":
                return 409, {"errors": [{"code": "STATE_ERROR", "detail": pid + " is not ready"}]}
            self.iaps[pid] = "WAITING_FOR_REVIEW"
            self.withdrawn.discard(pid)
            return 201, {}
        return 404, {"errors": [{"detail": f"fake: no {method} {path}"}]}


class ResubmitWithPurchases(unittest.TestCase):
    def setUp(self):
        self._sleep = time.sleep
        time.sleep = lambda _seconds: None
        self._scheme_bundles = submit.meta.scheme_bundles
        submit.meta.scheme_bundles = lambda: {"MinikPlus": "com.appsbybros.minik.plus"}

    def tearDown(self):
        time.sleep = self._sleep
        submit.meta.scheme_bundles = self._scheme_bundles

    def run_submit(self, fake, iaps, replace_build=True):
        submit.call = fake
        out = io.StringIO()
        with redirect_stdout(out):
            ok = submit.run("MinikPlus", "1.8.0", True, set(iaps), replace_build)
        return ok, out.getvalue()

    def test_purchases_in_review_go_back_with_the_new_build(self):
        """22 November: the purchases were In Review (not Waiting for Review) when the version was withdrawn."""
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1",
                           {"minik_plus_free_week": "IN_REVIEW", "minik_plus_full_acces": "IN_REVIEW",
                            "remove_ads_minik": "READY_TO_SUBMIT"},
                           {"old": "WAITING_FOR_REVIEW"})
        ok, out = self.run_submit(fake, [])
        self.assertTrue(ok, out)
        self.assertEqual(fake.iaps["minik_plus_free_week"], "WAITING_FOR_REVIEW", out)
        self.assertEqual(fake.iaps["minik_plus_full_acces"], "WAITING_FOR_REVIEW", out)
        self.assertEqual(fake.iaps["remove_ads_minik"], "READY_TO_SUBMIT", "an unnamed purchase stays out")
        self.assertEqual(fake.attached, "b2")

    def test_a_version_waiting_without_its_purchases_is_sent_again_with_them(self):
        """Today's Minik Plus: newest build attached, the two purchases Ready to Submit (left out)."""
        fake = FakeConnect("WAITING_FOR_REVIEW", "b2",
                           {"minik_plus_free_week": "READY_TO_SUBMIT", "minik_plus_full_acces": "READY_TO_SUBMIT"},
                           {"old": "WAITING_FOR_REVIEW"})
        ok, out = self.run_submit(fake, ["minik_plus_free_week", "minik_plus_full_acces"])
        self.assertTrue(ok, out)
        self.assertIn(("PATCH", "/reviewSubmissions/old"), fake.log)
        self.assertEqual(set(fake.iaps.values()), {"WAITING_FOR_REVIEW"}, out)
        # The version goes into the submission before its first purchase is added.
        order = [entry for entry in fake.log if entry[1] in ("/reviewSubmissionItems", "/inAppPurchaseSubmissions")]
        self.assertEqual(order[0], ("POST", "/reviewSubmissionItems"))

    def test_without_replace_build_a_waiting_version_is_left_alone_and_the_gap_is_reported(self):
        fake = FakeConnect("WAITING_FOR_REVIEW", "b2",
                           {"minik_plus_free_week": "READY_TO_SUBMIT", "minik_plus_full_acces": "READY_TO_SUBMIT"},
                           {"old": "WAITING_FOR_REVIEW"})
        ok, out = self.run_submit(fake, ["minik_plus_free_week", "minik_plus_full_acces"], replace_build=False)
        self.assertTrue(ok)
        self.assertNotIn(("PATCH", "/reviewSubmissions/old"), fake.log)
        self.assertIn("waits for review without: minik_plus_free_week, minik_plus_full_acces", out)

    def test_a_first_purchase_goes_in_as_its_own_version_item(self):
        """29 November: Apple refused /inAppPurchaseSubmissions for Minik Plus English's first purchases."""
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1",
                           {"minik_english_free_week": "WAITING_FOR_REVIEW", "minik_english_full_acces": "WAITING_FOR_REVIEW"},
                           {"old": "WAITING_FOR_REVIEW"}, first_purchase=True)
        ok, out = self.run_submit(fake, ["minik_english_free_week", "minik_english_full_acces"])
        self.assertTrue(ok, out)
        self.assertEqual(set(fake.iaps.values()), {"WAITING_FOR_REVIEW"}, out)
        self.assertIn(("GET", "/v2/inAppPurchases/iap-minik_english_full_acces/versions?limit=50"), fake.log)

    def test_the_version_is_added_once_the_cancelled_review_lets_go_of_it(self):
        """29 November: Minik Plus's version was still part of the cancelled submission (ITEM_PART_OF_ANOTHER_SUBMISSION)."""
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1", {"minik_plus_full_acces": "READY_TO_SUBMIT"},
                           {"old": "WAITING_FOR_REVIEW"}, held=2)
        ok, out = self.run_submit(fake, ["minik_plus_full_acces"])
        self.assertTrue(ok, out)
        self.assertIn("still holds the version", out)
        self.assertEqual(fake.version_state, "WAITING_FOR_REVIEW")

    def test_purchases_of_other_apps_in_iaps_are_not_counted_and_a_draft_version_is_sent(self):
        """29 November: one run named both Plus apps' purchases; Minik Plus English's version waited in a draft."""
        fake = FakeConnect("READY_FOR_REVIEW", "b2", {"minik_plus_full_acces": "READY_TO_SUBMIT"},
                           {"draft": "READY_FOR_REVIEW"}, first_purchase=True)
        fake.items["draft"] = ["version"]
        ok, out = self.run_submit(fake, ["minik_plus_full_acces", "minik_english_full_acces"])
        self.assertTrue(ok, out)
        self.assertEqual(fake.version_state, "WAITING_FOR_REVIEW")
        self.assertEqual(fake.iaps["minik_plus_full_acces"], "WAITING_FOR_REVIEW")
        self.assertNotIn("minik_english_full_acces", out.split("SUBMITTED", 1)[1])

    def test_a_version_already_in_the_draft_is_not_an_error(self):
        """29 November: Minik Plus English's version was in the draft, but the item list did not show it."""
        fake = FakeConnect("READY_FOR_REVIEW", "b2", {"minik_english_full_acces": "READY_TO_SUBMIT"},
                           {"draft": "READY_FOR_REVIEW"}, first_purchase=True)
        fake.items["draft"] = ["version"]
        fake.hide_items = True
        ok, out = self.run_submit(fake, ["minik_english_full_acces"])
        self.assertTrue(ok, out)
        self.assertIn("already in this review submission", out)
        self.assertEqual(fake.iaps["minik_english_full_acces"], "WAITING_FOR_REVIEW")

    def test_purchases_that_never_return_stop_the_resubmission(self):
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1",
                           {"minik_plus_free_week": "IN_REVIEW"}, {"old": "WAITING_FOR_REVIEW"}, return_delay=10**6)
        ok, out = self.run_submit(fake, [])
        self.assertFalse(ok)
        self.assertIn("still in the cancelled review", out)
        self.assertNotIn(("PATCH", "/reviewSubmissions/new"), fake.log, "nothing is submitted without them")

    def test_a_purchase_that_cannot_be_added_stops_before_submitting(self):
        fake = FakeConnect("DEVELOPER_REJECTED", "b2", {"minik_plus_full_acces": "READY_TO_SUBMIT"}, {})
        original = fake.__call__

        def refuse_purchases(method, path, body=None):
            purchase_item = path == "/reviewSubmissionItems" and "inAppPurchaseVersion" in body["data"]["relationships"]
            if path == "/inAppPurchaseSubmissions" or purchase_item:
                fake.log.append((method, path))
                return 409, {"errors": [{"code": "STATE_ERROR.FIRST_NON_CONSUMABLE_MUST_BE_SUBMITTED_ON_VERSION"}]}
            return original(method, path, body)

        submit.call = refuse_purchases
        out = io.StringIO()
        with redirect_stdout(out):
            ok = submit.run("MinikPlus", "1.8.0", True, {"minik_plus_full_acces"}, False)
        self.assertFalse(ok)
        self.assertNotEqual(fake.version_state, "WAITING_FOR_REVIEW", out.getvalue())


class NewVersionNumber(unittest.TestCase):
    """29 December 2026: Spud 0.39 waited for review with its purchase when 0.40 (new build, new number) was ready."""

    def setUp(self):
        self._sleep = time.sleep
        time.sleep = lambda _seconds: None
        self._scheme_bundles = submit.meta.scheme_bundles
        submit.meta.scheme_bundles = lambda: {"MinikPlus": "com.appsbybros.minik.plus"}

    def tearDown(self):
        time.sleep = self._sleep
        submit.meta.scheme_bundles = self._scheme_bundles

    def run_submit(self, fake, submitting, replace_build):
        submit.call = fake
        out = io.StringIO()
        with redirect_stdout(out):
            ok = submit.run("MinikPlus", "1.8.1", submitting, set(), replace_build)
        return ok, out.getvalue()

    def test_the_waiting_version_is_withdrawn_renamed_and_sent_with_the_new_build(self):
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1", {"spud_full": "WAITING_FOR_REVIEW"}, {"old": "WAITING_FOR_REVIEW"})
        ok, out = self.run_submit(fake, True, True)
        self.assertTrue(ok, out)
        self.assertEqual(fake.version_string, "1.8.1")
        self.assertEqual(fake.attached, "b2")
        self.assertEqual(fake.version_state, "WAITING_FOR_REVIEW")
        self.assertEqual(fake.iaps["spud_full"], "WAITING_FOR_REVIEW", "its purchase goes back with it")
        self.assertLess(fake.log.index(("PATCH", "/appStoreVersions/v1")),
                        fake.log.index(("PATCH", "/appStoreVersions/v1/relationships/build")),
                        "renamed before the new build (Apple matches the build's version number)")

    def test_without_replace_build_nothing_is_withdrawn(self):
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1", {}, {"old": "WAITING_FOR_REVIEW"})
        ok, out = self.run_submit(fake, True, False)
        self.assertFalse(ok)
        self.assertIn("submit with replace_build", out)
        self.assertEqual(fake.submissions["old"], "WAITING_FOR_REVIEW")
        self.assertEqual(fake.version_string, "1.8.0")

    def test_check_only_reports_it(self):
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1", {}, {"old": "WAITING_FOR_REVIEW"})
        ok, out = self.run_submit(fake, False, False)
        self.assertTrue(ok, out)
        self.assertIn("waits for review", out)
        self.assertIn("newest processed build of 1.8.1: 2241", out)
        self.assertFalse(any(method != "GET" for method, _ in fake.log))

    def test_without_a_processed_build_the_waiting_version_stays_in_review(self):
        fake = FakeConnect("WAITING_FOR_REVIEW", "b1", {}, {"old": "WAITING_FOR_REVIEW"})
        original = fake.__call__

        def no_builds(method, path, body=None):
            if method == "GET" and path.startswith("/builds?"):
                fake.log.append((method, path))
                return 200, {"data": []}
            return original(method, path, body)

        submit.call = no_builds
        out = io.StringIO()
        with redirect_stdout(out):
            ok = submit.run("MinikPlus", "1.8.1", True, set(), True)
        self.assertFalse(ok)
        self.assertEqual(fake.submissions["old"], "WAITING_FOR_REVIEW", out.getvalue())
        self.assertEqual(fake.version_string, "1.8.0")


class StorePageReport(unittest.TestCase):
    """The read-only report of the forms besides texts, screenshots and build (29 November 2026: the owner asked
    to get every remaining app ready to submit)."""

    def setUp(self):
        self.saved = submit.call

    def tearDown(self):
        submit.call = self.saved

    def report(self, rating, review, category="GAMES", prices=("0.0",)):
        def fake(method, path, body=None):
            assert method == "GET", path
            if path.startswith("/apps/app1/appInfos"):
                return 200, {"data": [{"id": "live", "attributes": {"state": "READY_FOR_DISTRIBUTION"}},
                                      {"id": "draft", "attributes": {"state": "PREPARE_FOR_SUBMISSION",
                                                                     "appStoreAgeRating": "FOUR_PLUS"}}]}
            if path == "/appInfos/draft/primaryCategory":
                return 200, {"data": {"id": category} if category else None}
            if path == "/appInfos/draft/ageRatingDeclaration":
                return 200, {"data": {"attributes": rating}}
            if path == "/apps/app1/appPriceSchedule":
                return 200, {"data": {"id": "app1", "type": "appPriceSchedules"}}
            if path.startswith("/appPriceSchedules/app1/manualPrices"):
                return 200, {"data": [], "included": [{"type": "appPricePoints", "attributes": {"customerPrice": p}}
                                                      for p in prices]}
            if path == "/appStoreVersions/v1/appStoreReviewDetail":
                return 200, {"data": {"attributes": review} if review is not None else None}
            raise AssertionError(path)
        submit.call = fake
        out = io.StringIO()
        with redirect_stdout(out):
            submit.store_page_report({"id": "app1", "attributes": {"contentRightsDeclaration": None}}, "v1")
        return out.getvalue()

    def test_names_what_is_missing_and_never_prints_contact_details(self):
        out = self.report({"violenceCartoonOrFantasy": "NONE", "gamblingSimulated": None, "kidsAgeBand": None},
                          {"contactFirstName": "A", "contactLastName": "B", "contactPhone": "+972 50",
                           "contactEmail": "x@y.z", "demoAccountRequired": False, "notes": "abc"},
                          category=None, prices=())
        self.assertIn("content rights: NOT ANSWERED", out)
        self.assertIn("primary category: NOT SET", out)
        self.assertIn("unanswered: gamblingSimulated", out)
        self.assertNotIn("kidsAgeBand", out)
        self.assertIn("price: NOT SET", out)
        self.assertIn("contact complete", out)
        self.assertNotIn("x@y.z", out)
        self.assertNotIn("+972", out)

    def test_complete_page(self):
        out = self.report({"violenceCartoonOrFantasy": "NONE"}, None)
        self.assertIn("primary category: GAMES", out)
        self.assertIn("every question answered", out)
        self.assertIn("price: free", out)
        self.assertIn("App Review information: NOT FILLED IN", out)


if __name__ == "__main__":
    unittest.main()
