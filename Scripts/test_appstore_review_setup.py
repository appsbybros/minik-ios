"""Offline tests of Scripts/appstore-review-setup.py against a fake App Store Connect (no key, no network).

    python3 Scripts/test_appstore_review_setup.py

Pins: the guard (no submission, withdrawal, release or purchase write; renaming only with --open-version), the dry
run sends nothing, the contact person is copied but never printed, every age rating question must be answered (with
the right kind of value), a price is only ever set to free and never changed, and a second run changes nothing.
"""
import copy
import importlib.util
import io
import json
import re
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("appstore_review_setup", ROOT / "Scripts" / "appstore-review-setup.py")
setup = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(setup)

CONTACT = {"contactFirstName": "Secretfirst", "contactLastName": "Secretlast", "contactPhone": "+000 SECRETPHONE",
           "contactEmail": "secret@example.invalid"}
QUESTIONS = {"advertising": None, "contests": None, "messagingAndChat": None, "violenceCartoonOrFantasy": None,
             "sharedLocation": None, "kidsAgeBand": None}
REFERENCE_RATING = {"advertising": False, "contests": "INFREQUENT_OR_MILD", "messagingAndChat": True,
                    "violenceCartoonOrFantasy": "NONE", "sharedLocation": False, "kidsAgeBand": None}
ANSWERS = {"advertising": True, "contests": "INFREQUENT_OR_MILD", "messagingAndChat": False,
           "violenceCartoonOrFantasy": "NONE", "sharedLocation": False}


class FakeConnect:
    """Two apps: the target (app1, version v1 "1.0.19") and the reference with a complete contact (ref)."""

    def __init__(self, version_string="1.0.19", version_state="PREPARE_FOR_SUBMISSION", priced=None):
        self.writes = []
        self.apps = {"app1": {"bundleId": "com.example.target", "contentRightsDeclaration": None},
                     "ref": {"bundleId": "com.example.ref", "contentRightsDeclaration": "DOES_NOT_USE_THIRD_PARTY_CONTENT"}}
        self.version = {"id": "v1", "versionString": version_string, "appStoreState": version_state}
        self.build = None
        self.categories = {"primaryCategory": None, "primarySubcategoryOne": None, "primarySubcategoryTwo": None,
                           "secondaryCategory": None}
        self.rating = dict(QUESTIONS)
        self.detail = None
        self.prices = priced  # None, or a customer price string
        self.availability = None
        self.refuse_rename = False

    def __call__(self, method, path, body):
        bare, _, query = path.partition("?")
        if method == "GET":
            return self.get(bare, query)
        self.writes.append((method, bare, copy.deepcopy(body)))
        attributes = (body.get("data") or {}).get("attributes", {}) if isinstance(body.get("data"), dict) else {}
        if bare == "/v1/apps/app1":
            self.apps["app1"].update(attributes)
        elif bare == "/v1/appInfos/info1":
            for name, rel in body["data"]["relationships"].items():
                self.categories[name] = rel["data"]["id"]
        elif bare == "/v1/ageRatingDeclarations/rating1":
            self.rating.update(attributes)
        elif bare == "/v1/appPriceSchedules":
            self.prices = "0.0"
        elif bare == "/v2/appAvailabilities":
            self.availability = [i["relationships"]["territory"]["data"]["id"] for i in body["included"]
                                 if i["attributes"]["available"]]
            self.closed = [i["relationships"]["territory"]["data"]["id"] for i in body["included"]
                           if not i["attributes"]["available"]]
        elif bare == "/v1/appStoreReviewDetails":
            self.detail = dict(attributes)
            return 201, {"data": {"id": "detail1", "attributes": self.detail}}
        elif bare == "/v1/appStoreReviewDetails/detail1":
            self.detail.update(attributes)
        elif bare == "/v1/appStoreVersions/v1":
            if self.refuse_rename:
                return 409, {"errors": [{"code": "ENTITY_ERROR", "detail": "cannot be edited"}]}
            self.version.update(attributes)
        elif bare == "/v1/appStoreVersions/v1/relationships/build":
            self.build = body["data"]["id"]
            return 204, {}
        return 200, {"data": {}}

    def get(self, bare, query):
        if bare == "/v1/apps":
            bundle = re.search(r"filter\[bundleId\]=([^&]+)", query).group(1)
            bundle = setup.urllib.parse.unquote(bundle)
            return 200, {"data": [{"id": k, "attributes": v} for k, v in self.apps.items() if v["bundleId"] == bundle]}
        if bare == "/v1/apps/app1/appStoreVersions":
            return 200, {"data": [{"id": "v1", "attributes": dict(self.version)}]}
        if bare == "/v1/apps/ref/appStoreVersions":
            return 200, {"data": [{"id": "rv", "attributes": {"versionString": "0.39", "createdDate": "2026-12-24"}}]}
        if bare == "/v1/appStoreVersions/rv/appStoreReviewDetail":
            return 200, {"data": {"id": "rd", "attributes": dict(CONTACT, notes="ref notes")}}
        if bare == "/v1/appStoreVersions/v1/appStoreReviewDetail":
            return 200, {"data": {"id": "detail1", "attributes": dict(self.detail)} if self.detail is not None else None}
        if bare in ("/v1/apps/app1/appInfos", "/v1/apps/ref/appInfos"):
            info = "info1" if "app1" in bare else "refinfo"
            return 200, {"data": [{"id": info, "attributes": {"state": "PREPARE_FOR_SUBMISSION"}}]}
        if bare == "/v1/appInfos/info1":
            return 200, {"data": {"relationships": {k: {"data": {"id": v} if v else None} for k, v in self.categories.items()}}}
        if bare == "/v1/appInfos/refinfo":
            return 200, {"data": {"relationships": {"primaryCategory": {"data": {"id": "GAMES"}}}}}
        if bare.startswith("/v1/appCategories/"):
            category = bare.rsplit("/", 1)[1]
            parent = "GAMES" if category.startswith("GAMES_") else None
            return 200, {"data": {"id": category, "relationships": {"parent": {"data": {"id": parent} if parent else None}}}}
        if bare == "/v1/appInfos/info1/ageRatingDeclaration":
            return 200, {"data": {"id": "rating1", "attributes": dict(self.rating)}}
        if bare == "/v1/appInfos/refinfo/ageRatingDeclaration":
            return 200, {"data": {"id": "refrating", "attributes": dict(REFERENCE_RATING)}}
        if bare == "/v1/apps/app1/appPriceSchedule":
            return 200, {"data": {"id": "app1"}}
        if bare == "/v1/appPriceSchedules/app1/manualPrices":
            if self.prices is None:
                return 200, {"data": [], "included": []}
            return 200, {"data": [{"id": "p"}], "included": [{"type": "appPricePoints", "attributes": {"customerPrice": self.prices}}]}
        if bare == "/v1/apps/app1/appPricePoints":
            return 200, {"data": [{"id": "free-usa", "attributes": {"customerPrice": "0.0"}},
                                  {"id": "099-usa", "attributes": {"customerPrice": "0.99"}}]}
        if bare == "/v1/apps/app1/appAvailabilityV2":
            return (200, {"data": {"id": "av1", "attributes": {"availableInNewTerritories": True}}}) if self.availability \
                else (404, {"errors": [{"detail": "none"}]})
        if bare == "/v1/apps/ref/appAvailabilityV2":
            return 200, {"data": {"id": "refav", "attributes": {"availableInNewTerritories": True}}}
        if bare == "/v2/appAvailabilities/refav/territoryAvailabilities":
            return 200, {"data": [{"attributes": {"available": t != "CHN"}, "relationships": {"territory": {"data": {"id": t}}}}
                                  for t in ("USA", "ISR", "GBR", "CHN")]}
        if bare == "/v2/appAvailabilities/av1/territoryAvailabilities":
            return 200, {"data": [{"attributes": {"available": True}, "relationships": {"territory": {"data": {"id": t}}}}
                                  for t in self.availability]}
        if bare == "/v1/builds":
            return 200, {"data": [{"id": "b2581", "attributes": {"version": "2581"}}]}
        if bare == "/v1/appStoreVersions/v1/build":
            return 200, {"data": {"id": self.build, "attributes": {"version": "old"}} if self.build else None}
        if bare == "/v1/reviewSubmissions":
            return 200, {"data": [{"id": "sub1", "attributes": {"state": "UNRESOLVED_ISSUES"}}]}
        if bare == "/v1/reviewSubmissions/sub1/items":
            return 200, {"data": [{"id": "item1", "attributes": {"state": "READY_FOR_REVIEW"},
                                   "relationships": {"appStoreVersion": {"data": {"id": "v1"}}}}]}
        return 404, {"errors": [{"detail": f"fake: no {bare}"}]}


def config(**changes):
    value = {"contentRights": "DOES_NOT_USE_THIRD_PARTY_CONTENT",
             "categories": {"primary": "GAMES", "primarySubcategoryOne": "GAMES_SPORTS", "primarySubcategoryTwo": "GAMES_FAMILY"},
             "ageRatingReference": "Ref", "ageRating": dict(ANSWERS), "price": "free", "reviewContactFrom": ["Ref"],
             "demoAccountRequired": False}
    value.update(changes)
    return value


class ReviewSetupTests(unittest.TestCase):
    def run_main(self, fake, cfg, notes="How to play: tap.", extra=(), version="1.0.19"):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "Target.json").write_text(json.dumps(cfg), encoding="utf-8")
            Path(folder, "Target-notes.txt").write_text(notes, encoding="utf-8")
            setup.meta.scheme_bundles = lambda source=None: {"Target": "com.example.target", "Ref": "com.example.ref"}
            setup.meta.app_versions = lambda: {"Target": version, "Ref": "0.39"}
            out = io.StringIO()
            with redirect_stdout(out):
                code = setup.main(["--apps", "Target", "--review-root", folder, *extra], transport=fake)
        return code, out.getvalue()

    def test_guard(self):
        refused = [("PATCH", "/v1/reviewSubmissions/s1", {"data": {"attributes": {"submitted": True}}}),
                   ("POST", "/v1/reviewSubmissionItems", {"data": {}}),
                   ("POST", "/v1/appStoreVersionReleaseRequests", {"data": {}}),
                   ("GET", "/v1/appStoreVersions/v1/appStoreVersionPhasedRelease", None),
                   ("POST", "/v1/inAppPurchasePriceSchedules", {"data": {}}),
                   ("PATCH", "/v1/apps/a1", {"data": {"attributes": {"name": "x"}}}),
                   ("PATCH", "/v1/appStoreVersions/v1", {"data": {"attributes": {"versionString": "1.5.3"}}}),
                   ("PATCH", "/v1/appStoreReviewDetails/d1", {"data": {"attributes": {"demoAccountPassword": "x"}}}),
                   ("DELETE", "/v1/appStoreReviewDetails/d1", None)]
        for method, path, body in refused:
            with self.assertRaises(setup.Refused, msg=f"{method} {path}"):
                setup.check_request(method, path, body)
        setup.check_request("PATCH", "/v1/appStoreVersions/v1", {"data": {"attributes": {"versionString": "1.5.3"}}},
                            open_version=True)
        with self.assertRaises(setup.Refused):
            setup.check_request("PATCH", "/v1/appStoreVersions/v1", {"data": {"attributes": {"releaseType": "MANUAL"}}},
                                open_version=True)

    def test_dry_run_sends_nothing_and_never_prints_the_contact(self):
        fake = FakeConnect()
        code, out = self.run_main(fake, config(), extra=["--dry-run"])
        self.assertEqual(code, 0, out)
        self.assertEqual(fake.writes, [])
        for value in CONTACT.values():
            self.assertNotIn(value, out)
        for expected in ("would content rights", "would categories", "would age rating", "would price: free",
                         "would availability: the 3 territories of Ref (not CHN)", "would App Review information"):
            self.assertIn(expected, out)

    def test_real_run_fills_everything_then_changes_nothing(self):
        fake = FakeConnect()
        code, out = self.run_main(fake, config())
        self.assertEqual(code, 0, out)
        for value in CONTACT.values():
            self.assertNotIn(value, out)
        self.assertEqual(fake.apps["app1"]["contentRightsDeclaration"], "DOES_NOT_USE_THIRD_PARTY_CONTENT")
        self.assertEqual(fake.categories["primaryCategory"], "GAMES")
        self.assertEqual(fake.categories["primarySubcategoryTwo"], "GAMES_FAMILY")
        self.assertEqual({k: fake.rating[k] for k in ANSWERS}, ANSWERS)
        self.assertEqual(fake.prices, "0.0")
        price = next(body for method, path, body in fake.writes if path == "/v1/appPriceSchedules")
        self.assertEqual(price["included"][0]["relationships"]["appPricePoint"]["data"]["id"], "free-usa")
        self.assertEqual(sorted(fake.availability), ["GBR", "ISR", "USA"])
        self.assertEqual(fake.closed, ["CHN"])  # Apple wants every territory, the closed ones as not available
        self.assertEqual({k: fake.detail[k] for k in CONTACT}, CONTACT)
        self.assertIs(fake.detail["demoAccountRequired"], False)
        self.assertEqual(fake.detail["notes"], "How to play: tap.")
        writes = len(fake.writes)
        code, out = self.run_main(fake, config())
        self.assertEqual(code, 0, out)
        self.assertEqual(len(fake.writes), writes, "a second run changed something")

    def test_unanswered_question_stops_the_age_rating(self):
        fake = FakeConnect()
        answers = dict(ANSWERS)
        del answers["sharedLocation"]
        code, out = self.run_main(fake, config(ageRating=answers))
        self.assertEqual(code, 1)
        self.assertIn("questions not answered in Target.json: sharedLocation", out)
        self.assertFalse(any(path.startswith("/v1/ageRatingDeclarations") for _, path, _ in fake.writes))

    def test_wrong_kind_of_answer_is_refused(self):
        fake = FakeConnect()
        code, out = self.run_main(fake, config(ageRating=dict(ANSWERS, contests=False)))
        self.assertEqual(code, 1)
        self.assertIn("contests: App Store Connect uses str values", out)
        self.assertFalse(any(path.startswith("/v1/ageRatingDeclarations") for _, path, _ in fake.writes))

    def test_only_unanswered(self):
        fake = FakeConnect()
        fake.rating.update({"advertising": False, "contests": "NONE", "messagingAndChat": False,
                            "violenceCartoonOrFantasy": "NONE"})
        code, out = self.run_main(fake, config(ageRatingOnlyUnanswered=True, ageRating={"sharedLocation": False}))
        self.assertEqual(code, 0, out)
        rating = [body for _, path, body in fake.writes if path.startswith("/v1/ageRatingDeclarations")]
        self.assertEqual(rating[0]["data"]["attributes"], {"sharedLocation": False})
        self.assertEqual(fake.rating["contests"], "NONE")

    def test_a_set_price_is_never_changed(self):
        fake = FakeConnect(priced="2.99")
        code, out = self.run_main(fake, config())
        self.assertIn("a price is set (2.99); not changed", out)
        self.assertFalse(any(path == "/v1/appPriceSchedules" for _, path, _ in fake.writes))

    def test_open_version_renames_and_attaches_the_build(self):
        fake = FakeConnect(version_string="1.5.1", version_state="READY_FOR_REVIEW")
        code, out = self.run_main(fake, config(), version="1.5.3")
        self.assertEqual(code, 1)
        self.assertIn("no App Store version 1.5.3", out)
        self.assertFalse(any(path.startswith("/v1/appStoreVersions") for _, path, _ in fake.writes))
        code, out = self.run_main(fake, config(), version="1.5.3", extra=["--open-version", "--dry-run"])
        self.assertIn("would rename version 1.5.1 (READY_FOR_REVIEW) to 1.5.3", out)
        self.assertIn("would attach build 1.5.3 (2581)", out)
        self.assertIn("review submission sub1: UNRESOLVED_ISSUES; item item1 READY_FOR_REVIEW (appStoreVersion v1)", out)
        code, out = self.run_main(fake, config(), version="1.5.3", extra=["--open-version"])
        self.assertEqual(code, 0, out)
        self.assertEqual(fake.version["versionString"], "1.5.3")
        self.assertEqual(fake.build, "b2581")

    def test_refused_rename_tells_the_owner_and_changes_no_build(self):
        fake = FakeConnect(version_string="1.5.1", version_state="READY_FOR_REVIEW")
        fake.refuse_rename = True
        code, out = self.run_main(fake, config(), version="1.5.3", extra=["--open-version"])
        self.assertEqual(code, 1)
        self.assertIn("Remove from review", out)
        self.assertIsNone(fake.build)

    def test_offline_check(self):
        bundles = {"Target": "x", "Ref": "y"}
        self.assertEqual(setup.check_config("Target", config(), "notes", bundles), [])
        problems = setup.check_config("Target", config(price="0.99", reviewContactFrom=["Target"]), "x" * 4001, bundles)
        self.assertTrue(any("price must be" in p for p in problems))
        self.assertTrue(any("names the app itself" in p for p in problems))
        self.assertTrue(any("4001 characters" in p for p in problems))
        for scheme in ("MinikPingPong", "MinikMultiPingPong", "MinikMaze"):
            cfg, problem = setup.load_config(scheme)
            self.assertIsNone(problem, scheme)
            self.assertEqual(setup.check_config(scheme, cfg, setup.load_notes(scheme), REAL_BUNDLES), [], scheme)


REAL_BUNDLES = setup.meta.scheme_bundles()

if __name__ == "__main__":
    unittest.main(verbosity=2)
