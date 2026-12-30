"""Offline tests of Scripts/appstore-subscription.py:  python Scripts/test_appstore_subscription.py"""
import copy
import importlib.util
import json
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("appstore_subscription", HERE / "appstore-subscription.py")
sub = importlib.util.module_from_spec(spec)
spec.loader.exec_module(sub)
CONFIG = sub.load_config("MinikPlus")
ENGLISH = sub.load_config("MinikPlusEnglish")
TERRITORIES = ["ISR", "USA", "GBR"]


class FakeApi:
    """Answers reads like App Store Connect for an app without the subscription; records every write."""

    def __init__(self, group=False, subscription=None, priced=False, codes=False, once_price="249.00"):
        self.calls = []
        self.group, self.subscription, self.priced, self.codes, self.once_price = group, subscription, priced, codes, once_price

    def __call__(self, method, path, body):
        self.calls.append((method, path, body))
        if method != "GET":
            kind = body["data"]["type"]
            return 201, {"data": {"type": kind, "id": f"new-{kind}", "attributes": body["data"].get("attributes", {})}}
        if path.startswith("/v1/apps?"):
            return 200, {"data": [{"id": "app1", "attributes": {"bundleId": CONFIG["bundleId"]}}]}
        if "/subscriptionGroups?" in path:
            return 200, {"data": [{"id": "g1", "attributes": {"referenceName": "Minik Plus"}}] if self.group else []}
        if "/subscriptionGroupLocalizations" in path or "/subscriptionLocalizations" in path:
            return 200, {"data": []}
        if "/subscriptionGroups/" in path and "/subscriptions" in path:
            return 200, {"data": [self.subscription] if self.subscription else []}
        if path.startswith("/v1/territories"):
            return 200, {"data": [{"id": t} for t in TERRITORIES]}
        if path.endswith("/subscriptionAvailability"):
            return 200, {"data": None}
        if path.endswith("/appStoreReviewScreenshot"):
            return 200, {"data": None}
        if "/prices?" in path and "/subscriptions/" in path:
            if not self.priced:
                return 200, {"data": [], "included": []}
            return 200, {"data": [{"id": "sp1", "relationships": {"territory": {"data": {"id": "ISR"}},
                                                                  "subscriptionPricePoint": {"data": {"id": "isr-29.90"}}}}],
                         "included": [{"type": "subscriptionPricePoints", "id": "isr-29.90", "attributes": {"customerPrice": "29.90"}}]}
        if "/subscriptions/" in path and "/pricePoints?" in path:
            return 200, {"data": [{"id": f"isr-{c}", "attributes": {"customerPrice": c}} for c in ("24.90", "29.90", "34.90")]}
        if "/equalizations" in path:
            return 200, {"data": [{"id": "usa-7.99", "attributes": {"customerPrice": "7.99"},
                                   "relationships": {"territory": {"data": {"type": "territories", "id": "USA"}}}},
                                  {"id": "gbr-7.99", "attributes": {"customerPrice": "7.99"},
                                   "relationships": {"territory": {"data": {"type": "territories", "id": "GBR"}}}}]}
        if path.endswith("/offerCodes?limit=50") or "/offerCodes?" in path:
            return 200, {"data": [{"id": "oc1", "attributes": {"name": "Free week"}}] if self.codes else []}
        if "/oneTimeUseCodes" in path:
            return 200, {"data": [{"id": "ot1", "attributes": {"numberOfCodes": 10}}] if self.codes else []}
        if "/customCodes" in path:
            return 200, {"data": [{"id": "cc1", "attributes": {"customCode": "MINIK7", "numberOfCodes": 1000}}] if self.codes else []}
        if "/inAppPurchasesV2" in path:
            return 200, {"data": [{"id": "iap1", "attributes": {"productId": CONFIG["oneTimeProductId"]}}]}
        if "iapPriceSchedule" in path:
            return 200, {"data": {"id": "sched1", "relationships": {"baseTerritory": {"data": {"id": "USA"}}}}}
        if "/manualPrices" in path or "/automaticPrices" in path:
            if "/manualPrices" in path:
                return 200, {"data": [], "included": []}
            return 200, {"data": [{"id": "p1", "attributes": {}, "relationships": {
                "territory": {"data": {"id": "ISR"}}, "inAppPurchasePricePoint": {"data": {"id": "ipp-isr"}}}}],
                "included": [{"type": "inAppPurchasePricePoints", "id": "ipp-isr", "attributes": {"customerPrice": self.once_price}}]}
        if "/v2/inAppPurchases/" in path and "/pricePoints" in path:
            return 200, {"data": [{"id": f"ipp-{c}", "attributes": {"customerPrice": c}} for c in ("189.90", "199.90", "209.90")]}
        return 404, {"errors": [{"detail": f"not found: {path}"}]}


def writes(api, path=None):
    return [(m, p, b) for m, p, b in api.calls if m != "GET" and (path is None or p == path)]


class SettingsFile(unittest.TestCase):
    def test_both_files_are_valid_and_match_the_project(self):
        self.assertEqual(sub.check_config(CONFIG), [])
        self.assertEqual(sub.check_config(ENGLISH), [])
        self.assertEqual(sub.project_setting("MinikPlus", "MINIK_MONTHLY_PRODUCT_IDENTIFIER"), "minik_plus_monthly")
        self.assertEqual(sub.project_setting("MinikPlusEnglish", "MINIK_MONTHLY_PRODUCT_IDENTIFIER"), "minik_english_monthly")
        self.assertEqual(sub.project_setting("MinikPlus", "MINIK_FULL_ACCESS_PRODUCT_IDENTIFIER"), CONFIG["oneTimeProductId"])
        self.assertEqual(CONFIG["period"], "ONE_MONTH")
        self.assertEqual(set(CONFIG["localizations"]), {"en-US", "he"})
        self.assertEqual(set(ENGLISH["localizations"]), {"en-US"})
        # Custom codes are unique in the developer account.
        customs = [o["customCode"] for o in CONFIG["offerCodes"] + ENGLISH["offerCodes"]]
        self.assertEqual(len(customs), len(set(customs)))
        self.assertEqual({o["duration"] for o in CONFIG["offerCodes"]}, {"ONE_WEEK", "ONE_MONTH"})

    def test_too_long_texts_a_price_and_a_bad_code_are_refused(self):
        bad = copy.deepcopy(CONFIG)
        bad["localizations"]["he"]["description"] = "א" * 46
        bad["price"] = "29.90"
        bad["offerCodes"][0]["customCode"] = "minik"
        bad["offerCodes"][1]["oneTimeCodeCount"] = 10
        problems = " ".join(sub.check_config(bad))
        self.assertIn("oneTimeCodeCount must be 0 or from 500", problems)
        self.assertIn("he description has 46 characters", problems)
        self.assertIn("price does not belong", problems)
        self.assertIn("custom code minik", problems)

    def test_main_refuses_a_file_that_differs_from_the_project(self):
        original = sub.load_config
        try:
            changed = copy.deepcopy(CONFIG)
            changed["productId"] = "minik_plus_yearly"
            sub.load_config = lambda scheme: changed
            self.assertEqual(sub.main(["--app", "MinikPlus", "--check-only"]), 1)
        finally:
            sub.load_config = original
        self.assertEqual(sub.main(["--app", "MinikPlus", "--check-only"]), 0)


class Guard(unittest.TestCase):
    def test_never_submissions_releases_deletions_or_code_values(self):
        for method, path in [("POST", "/v1/subscriptionSubmissions"), ("POST", "/v1/reviewSubmissions"),
                             ("POST", "/v1/appStoreVersionReleaseRequests"), ("DELETE", "/v1/subscriptions/1"),
                             ("DELETE", "/v1/subscriptionGroups/1"), ("PATCH", "/v1/apps/1"),
                             ("GET", "/v1/subscriptionOfferCodeOneTimeUseCodes/1/values"),
                             ("PATCH", "/v1/subscriptionOfferCodes/1")]:
            with self.assertRaises(sub.Refused, msg=f"{method} {path}"):
                sub.check_request(method, path, {"data": {"attributes": {}}}, prices=True, codes=True, once_price=True)

    def test_prices_codes_and_the_one_time_price_need_their_options(self):
        price = {"data": {"attributes": {"startDate": None, "preserveCurrentPrice": False}}}
        code = {"data": {"attributes": {"name": "x", "offerMode": "FREE_TRIAL"}}}
        with self.assertRaises(sub.Refused):
            sub.check_request("POST", "/v1/subscriptionPrices", price)
        with self.assertRaises(sub.Refused):
            sub.check_request("POST", "/v1/subscriptionOfferCodes", code)
        with self.assertRaises(sub.Refused):
            sub.check_request("POST", "/v1/inAppPurchasePriceSchedules", {"data": {}})
        sub.check_request("POST", "/v1/subscriptionPrices", price, prices=True)
        sub.check_request("POST", "/v1/subscriptionOfferCodes", code, codes=True)
        sub.check_request("POST", "/v1/inAppPurchasePriceSchedules", {"data": {}}, once_price=True)
        with self.assertRaises(sub.Refused):  # only free periods
            sub.check_request("POST", "/v1/subscriptionOfferCodes",
                              {"data": {"attributes": {"name": "x", "offerMode": "PAY_UP_FRONT"}}}, codes=True)
        with self.assertRaises(sub.Refused):  # the length is never changed
            sub.check_request("PATCH", "/v1/subscriptions/1", {"data": {"attributes": {"subscriptionPeriod": "ONE_YEAR"}}})

    def test_dry_run_sends_no_change(self):
        api = FakeApi()
        asc = sub.Asc(dry_run=True, transport=api, price="29.90", codes=True, once_price="199.00")
        sub.fill(asc, CONFIG)
        self.assertTrue(all(method == "GET" for method, _, _ in api.calls))
        self.assertTrue(any("would create the subscription group" in line for line in asc.done))
        self.assertTrue(any("would create the offer code \"Free month\"" in line for line in asc.done))
        # The one-time purchase's price is read even when nothing of the subscription exists yet.
        self.assertTrue(any("before: Israel ₪249.00" in line for line in asc.report))
        self.assertTrue(any("would set the one-time purchase" in line for line in asc.done))


class Fill(unittest.TestCase):
    def test_creates_the_group_the_monthly_plan_its_languages_availability_and_price(self):
        api = FakeApi()
        asc = sub.Asc(dry_run=False, transport=api, price="29.90")
        sub.fill(asc, CONFIG)
        self.assertEqual(asc.errors, [])
        group = writes(api, "/v1/subscriptionGroups")[0][2]["data"]
        self.assertEqual(group["attributes"]["referenceName"], "Minik Plus")
        created = writes(api, "/v1/subscriptions")[0][2]["data"]
        self.assertEqual(created["attributes"]["productId"], "minik_plus_monthly")
        self.assertEqual(created["attributes"]["subscriptionPeriod"], "ONE_MONTH")
        self.assertEqual(created["attributes"]["groupLevel"], 1)
        self.assertIs(created["attributes"]["familySharable"], False)
        self.assertEqual(created["relationships"]["group"]["data"]["id"], "new-subscriptionGroups")
        locales = sorted(b["data"]["attributes"]["locale"] for _, _, b in writes(api, "/v1/subscriptionLocalizations"))
        self.assertEqual(locales, ["en-US", "he"])
        group_locales = sorted(b["data"]["attributes"]["locale"] for _, _, b in writes(api, "/v1/subscriptionGroupLocalizations"))
        self.assertEqual(group_locales, ["en-US", "he"])
        availability = writes(api, "/v1/subscriptionAvailabilities")[0][2]["data"]
        self.assertTrue(availability["attributes"]["availableInNewTerritories"])
        self.assertEqual(len(availability["relationships"]["availableTerritories"]["data"]), 3)
        prices = [b["data"]["relationships"] for _, _, b in writes(api, "/v1/subscriptionPrices")]
        self.assertEqual([p["territory"]["data"]["id"] for p in prices], ["ISR", "GBR", "USA"])  # Israel, the base, first
        self.assertEqual(prices[0]["subscriptionPricePoint"]["data"]["id"], "isr-29.90")
        self.assertEqual(prices[2]["subscriptionPricePoint"]["data"]["id"], "usa-7.99")
        self.assertFalse(writes(api, "/v1/subscriptionOfferCodes"))  # only with --codes
        self.assertFalse(writes(api, "/v1/inAppPurchasePriceSchedules"))  # only with --once-price

    def test_a_file_may_name_the_us_as_the_price_base(self):
        class UsBase(FakeApi):
            def __call__(self, method, path, body):
                if method == "GET" and "/subscriptions/" in path and "/pricePoints?" in path:
                    self.calls.append((method, path, body))
                    assert "filter[territory]=USA" in path, path
                    return 200, {"data": [{"id": f"usa-{c}", "attributes": {"customerPrice": c}} for c in ("1.99", "2.99", "3.99")]}
                if method == "GET" and "/equalizations" in path:
                    self.calls.append((method, path, body))
                    return 200, {"data": [{"id": "isr-10.90", "attributes": {"customerPrice": "10.90"},
                                           "relationships": {"territory": {"data": {"type": "territories", "id": "ISR"}}}},
                                          {"id": "gbr-2.99", "attributes": {"customerPrice": "2.99"},
                                           "relationships": {"territory": {"data": {"type": "territories", "id": "GBR"}}}}]}
                return super().__call__(method, path, body)
        config = copy.deepcopy(CONFIG)
        config["priceBaseTerritory"] = "USA"
        self.assertEqual(sub.check_config(config), [])
        api = UsBase()
        asc = sub.Asc(dry_run=False, transport=api, price="2.99")
        sub.fill(asc, config)
        self.assertEqual(asc.errors, [])
        prices = [b["data"]["relationships"] for _, _, b in writes(api, "/v1/subscriptionPrices")]
        self.assertEqual([p["territory"]["data"]["id"] for p in prices], ["USA", "GBR", "ISR"])  # the US, the base, first
        self.assertEqual(prices[0]["subscriptionPricePoint"]["data"]["id"], "usa-2.99")
        self.assertEqual(prices[2]["subscriptionPricePoint"]["data"]["id"], "isr-10.90")
        self.assertTrue(any("US$2.99 in the US (the base)" in line for line in asc.done))
        config["priceBaseTerritory"] = "FRA"
        self.assertTrue(any("priceBaseTerritory" in p for p in sub.check_config(config)))

    def test_an_existing_price_is_never_changed(self):
        existing = {"id": "s1", "attributes": {"productId": "minik_plus_monthly", "subscriptionPeriod": "ONE_MONTH",
                                               "name": CONFIG["referenceName"], "reviewNote": CONFIG["reviewNote"],
                                               "familySharable": False, "state": "MISSING_METADATA"}}
        api = FakeApi(group=True, subscription=existing, priced=True)
        asc = sub.Asc(dry_run=False, transport=api, price="34.90")
        sub.fill(asc, CONFIG)
        self.assertFalse(writes(api, "/v1/subscriptionPrices"))
        self.assertFalse(writes(api, "/v1/subscriptions"))
        self.assertFalse(writes(api, "/v1/subscriptionGroups"))
        self.assertTrue(any("a price is set" in line for line in asc.skipped))

    def test_the_closest_israeli_price_point_when_there_is_no_exact_one(self):
        api = FakeApi()
        asc = sub.Asc(dry_run=False, transport=api, price="30")
        sub.fill(asc, CONFIG)
        first = writes(api, "/v1/subscriptionPrices")[0][2]["data"]["relationships"]
        self.assertEqual(first["subscriptionPricePoint"]["data"]["id"], "isr-29.90")
        self.assertTrue(any("closest is ₪29.90" in line for line in asc.skipped))

    def test_offer_codes_are_free_periods_with_their_custom_and_one_time_codes(self):
        approved = {"id": "s1", "attributes": {"productId": "minik_plus_monthly", "subscriptionPeriod": "ONE_MONTH",
                                               "name": CONFIG["referenceName"], "reviewNote": CONFIG["reviewNote"],
                                               "familySharable": False, "state": "APPROVED"}}
        api = FakeApi(group=True, subscription=approved)
        asc = sub.Asc(dry_run=False, transport=api, price="29.90", codes=True)
        sub.fill(asc, CONFIG)
        self.assertEqual(asc.errors, [])
        codes = [b for _, _, b in writes(api, "/v1/subscriptionOfferCodes")]
        self.assertEqual([c["data"]["attributes"]["duration"] for c in codes], ["ONE_WEEK", "ONE_MONTH"])
        for code in codes:
            attributes = code["data"]["attributes"]
            self.assertEqual(attributes["offerMode"], "FREE_TRIAL")
            self.assertEqual(attributes["numberOfPeriods"], 1)
            territories = [i["relationships"]["territory"]["data"]["id"] for i in code["included"]]
            self.assertEqual(sorted(territories), sorted(TERRITORIES))
        customs = [b["data"]["attributes"]["customCode"] for _, _, b in writes(api, "/v1/subscriptionOfferCodeCustomCodes")]
        self.assertEqual(customs, ["MINIK7", "MINIK30"])
        one_time = [b["data"]["attributes"]["numberOfCodes"] for _, _, b in writes(api, "/v1/subscriptionOfferCodeOneTimeUseCodes")]
        self.assertEqual(one_time, [500, 500])  # Apple's smallest batch
        self.assertFalse(any("/values" in p for _, p, _ in api.calls))
        self.assertTrue(any("download the one-time codes" in line for line in asc.owner))

    def test_custom_and_one_time_codes_wait_until_apple_approves_the_subscription(self):
        api = FakeApi()  # a new subscription: MISSING_METADATA until it is reviewed with the app
        asc = sub.Asc(dry_run=False, transport=api, price="29.90", codes=True)
        sub.fill(asc, CONFIG)
        self.assertEqual(asc.errors, [])
        self.assertEqual(len(writes(api, "/v1/subscriptionOfferCodes")), 2)  # the offers themselves
        self.assertFalse(writes(api, "/v1/subscriptionOfferCodeCustomCodes"))
        self.assertFalse(writes(api, "/v1/subscriptionOfferCodeOneTimeUseCodes"))
        self.assertTrue(any("wait until Apple approves" in line for line in asc.skipped))
        self.assertTrue(any("run this again with codes" in line for line in asc.owner))

    def test_existing_offer_codes_are_reported_not_made_twice(self):
        existing = {"id": "s1", "attributes": {"productId": "minik_plus_monthly", "subscriptionPeriod": "ONE_MONTH",
                                               "name": CONFIG["referenceName"], "reviewNote": CONFIG["reviewNote"],
                                               "familySharable": False, "state": "APPROVED"}}
        api = FakeApi(group=True, subscription=existing, priced=True, codes=True)
        asc = sub.Asc(dry_run=False, transport=api, codes=True)
        sub.fill(asc, CONFIG)
        names = [b["data"]["attributes"]["name"] for _, _, b in writes(api, "/v1/subscriptionOfferCodes")]
        self.assertEqual(names, ["Free month"])  # "Free week" exists
        self.assertTrue(any("custom code MINIK7 exists" in line for line in asc.skipped))

    def test_the_one_time_price_is_set_only_when_it_differs(self):
        api = FakeApi(group=True, priced=True)
        asc = sub.Asc(dry_run=False, transport=api, once_price="199.00")
        sub.fill(asc, CONFIG)
        schedules = writes(api, "/v1/inAppPurchasePriceSchedules")
        self.assertEqual(len(schedules), 1)
        body = schedules[0][2]
        self.assertEqual(body["data"]["relationships"]["baseTerritory"]["data"]["id"], "ISR")
        self.assertEqual(body["included"][0]["relationships"]["inAppPurchasePricePoint"]["data"]["id"], "ipp-199.90")
        self.assertTrue(any("before: Israel ₪249.00" in line for line in asc.report))

        same = FakeApi(group=True, priced=True, once_price="199.00")
        asc = sub.Asc(dry_run=False, transport=same, once_price="199.00")
        sub.fill(asc, CONFIG)
        self.assertFalse(writes(same, "/v1/inAppPurchasePriceSchedules"))
        self.assertTrue(any("already costs ₪199.00" in line for line in asc.skipped))


if __name__ == "__main__":
    unittest.main(verbosity=1)
