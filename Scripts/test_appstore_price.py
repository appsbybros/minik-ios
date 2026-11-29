"""Offline tests of Scripts/appstore-price.py against a fake App Store Connect (no key, no network).

    python3 Scripts/test_appstore_price.py

The case of 29 November 2026: Minik Spud got a price by mistake and App Store Connect would not let the owner set it
back to free.
"""
import importlib.util
import io
import unittest
from contextlib import redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("appstore_price", ROOT / "Scripts" / "appstore-price.py")
price = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(price)


class FakeConnect:
    """One app with a price schedule, the United States price points (on two pages) and the schedule POST."""

    def __init__(self, current="4.99", refuse=False):
        self.current = current
        self.refuse = refuse
        self.posts = []

    def __call__(self, method, path, body=None):
        if method == "GET" and path.startswith("/apps?"):
            return 200, {"data": [{"id": "app1", "type": "apps"}]}
        if method == "GET" and path.startswith("/apps/app1/appPriceSchedule"):
            return 200, {"data": {"id": "app1", "type": "appPriceSchedules",
                                  "relationships": {"baseTerritory": {"data": {"type": "territories", "id": "USA"}}}}}
        if method == "GET" and path.startswith("/appPriceSchedules/app1/manualPrices"):
            point = "p-free" if self.current == "0.0" else "p-paid"
            return 200, {"data": [{"type": "appPrices", "id": "x", "attributes": {"startDate": None, "endDate": None},
                                   "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": point}},
                                                     "territory": {"data": {"type": "territories", "id": "USA"}}}}],
                         "included": [{"type": "appPricePoints", "id": point, "attributes": {"customerPrice": self.current}}]}
        if method == "GET" and path.startswith("/apps/app1/appPricePoints?") and "cursor" not in path:
            return 200, {"data": [{"id": "p-paid", "attributes": {"customerPrice": "4.99"}}],
                         "links": {"next": "https://api.appstoreconnect.apple.com/v1/apps/app1/appPricePoints?cursor=2"}}
        if method == "GET" and path.startswith("/apps/app1/appPricePoints?cursor=2"):
            return 200, {"data": [{"id": "p-free", "attributes": {"customerPrice": "0.0"}}], "links": {}}
        if method == "POST" and path == "/appPriceSchedules":
            self.posts.append(body)
            if self.refuse:
                return 409, {"errors": [{"title": "refused"}]}
            self.current = "0.0"
            return 201, {"data": {"id": "app1"}}
        raise AssertionError(f"unexpected {method} {path}")


class PriceTests(unittest.TestCase):
    def setUp(self):
        self.saved = (price.meta.http_call, price.meta.scheme_bundles)
        price.meta.scheme_bundles = lambda: {"MinikAmudu": "com.appsbybros.minik.spud"}

    def tearDown(self):
        price.meta.http_call, price.meta.scheme_bundles = self.saved

    def run_with(self, fake, make_free):
        price.meta.http_call = fake
        out = io.StringIO()
        with redirect_stdout(out):
            ok = price.run("MinikAmudu", make_free)
        return ok, out.getvalue()

    def test_check_only_reads(self):
        fake = FakeConnect()
        ok, out = self.run_with(fake, False)
        self.assertTrue(ok)
        self.assertEqual(fake.posts, [])
        self.assertIn("USA: 4.99", out)

    def test_free_posts_the_free_point_from_today(self):
        fake = FakeConnect()
        ok, out = self.run_with(fake, True)
        self.assertTrue(ok, out)
        self.assertEqual(len(fake.posts), 1)
        body = fake.posts[0]
        self.assertEqual(body["data"]["relationships"]["baseTerritory"]["data"]["id"], "USA")
        self.assertEqual(body["included"][0]["relationships"]["appPricePoint"]["data"]["id"], "p-free")
        self.assertIsNone(body["included"][0]["attributes"]["startDate"])
        self.assertIn("USA: FREE", out)

    def test_already_free_changes_nothing(self):
        fake = FakeConnect(current="0.0")
        ok, out = self.run_with(fake, True)
        self.assertTrue(ok)
        self.assertEqual(fake.posts, [])
        self.assertIn("already free", out)

    def test_never_priced_app_reads_as_no_price(self):
        fake = FakeConnect()
        original = fake.__call__

        def no_schedule(method, path, body=None):
            if method == "GET" and path.startswith("/appPriceSchedules/app1/manualPrices") and not fake.posts:
                return 404, {"errors": [{"title": "There is no resource of type 'null' with id 'app1'"}]}
            return original(method, path, body)
        ok, out = self.run_with(no_schedule, False)
        self.assertTrue(ok, out)
        self.assertIn("no manual price", out)

    def test_refusal_is_reported(self):
        fake = FakeConnect(refuse=True)
        ok, out = self.run_with(fake, True)
        self.assertFalse(ok)
        self.assertIn("HTTP 409", out)


if __name__ == "__main__":
    unittest.main()
