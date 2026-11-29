"""Reports an app's App Store price, or (--free) makes the app free.

    python3 Scripts/appstore-price.py --apps MinikAmudu --check
    python3 Scripts/appstore-price.py --apps MinikAmudu --free

The owner set a price on Minik Spud by mistake (29 November 2026) and App Store Connect would not let them change
it back; the app must be free (its one purchase is in the app). --check prints the price schedule: the base country
and every manual price with its start and end dates. --free replaces the schedule with one manual price, the free
price point of the United States (USD 0.00) from today, which App Store Connect applies to every country, and then
prints the new schedule. In-app purchases are separate resources and keep their own prices.

Only started by hand, --free only when the owner asked for it. Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY
and PyJWT with cryptography. Prints no secrets.
"""
import argparse
import importlib.util
import sys
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("appstore_metadata", ROOT / "Scripts" / "appstore-metadata.py")
meta = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(meta)

BASE_TERRITORY = "USA"


def get(path):
    status, payload = meta.http_call("GET", path)
    if status != 200:
        raise RuntimeError(f"GET {path.split('?')[0]}: HTTP {status}: {meta.errors_text(payload)}")
    return payload


def is_free(price):
    try:
        return float(price) == 0
    except (TypeError, ValueError):
        return False


def schedule(app_id):
    """(base territory, [(start, end, customer price, territory)]) of the app's manual prices."""
    payload = get(f"/apps/{app_id}/appPriceSchedule?include=baseTerritory")
    data = payload.get("data") or {}
    base = (((data.get("relationships") or {}).get("baseTerritory") or {}).get("data") or {}).get("id", "?")
    try:
        prices = get(f"/appPriceSchedules/{data.get('id', app_id)}/manualPrices?"
                     + urllib.parse.urlencode({"include": "appPricePoint,territory", "limit": "50"}))
    except RuntimeError as error:
        # An app whose "Pricing and Availability" was never filled in has no schedule to list (HTTP 404).
        if "HTTP 404" not in str(error):
            raise
        return base, []
    points = {item["id"]: item.get("attributes", {}) for item in prices.get("included", [])
              if item.get("type") == "appPricePoints"}
    rows = []
    for price in prices.get("data", []):
        attributes = price.get("attributes", {})
        relationships = price.get("relationships", {})
        point = ((relationships.get("appPricePoint") or {}).get("data") or {}).get("id")
        territory = ((relationships.get("territory") or {}).get("data") or {}).get("id", "?")
        rows.append((attributes.get("startDate"), attributes.get("endDate"),
                     points.get(point, {}).get("customerPrice", "?"), territory))
    return base, rows


def free_price_point(app_id):
    path = f"/apps/{app_id}/appPricePoints?" + urllib.parse.urlencode({"filter[territory]": BASE_TERRITORY, "limit": "200"})
    while path:
        payload = get(path)
        for point in payload.get("data", []):
            if is_free(point.get("attributes", {}).get("customerPrice")):
                return point["id"]
        following = (payload.get("links") or {}).get("next")
        path = following.split("/v1", 1)[1] if following else None
    return None


def show(base, rows):
    print(f"   base country: {base}")
    if not rows:
        print("   no manual price (App Store Connect shows no price set)")
    for start, end, price, territory in rows:
        label = "FREE" if is_free(price) else price
        print(f"   {territory}: {label} from {start or 'the start'} until {end or 'no end'}")


def run(scheme, make_free):
    bundle_id = meta.scheme_bundles().get(scheme)
    print(f"== {scheme} ({bundle_id})")
    apps = get("/apps?" + urllib.parse.urlencode({"filter[bundleId]": bundle_id})).get("data", [])
    if not apps:
        print("   no App Store Connect app with this bundle ID")
        return False
    app_id = apps[0]["id"]
    base, rows = schedule(app_id)
    show(base, rows)
    current = [row for row in rows if row[1] is None]
    if not make_free:
        return True
    if current and all(is_free(row[2]) for row in current):
        print("   already free: nothing changed")
        return True
    point = free_price_point(app_id)
    if point is None:
        print(f"::error::App Store Connect offered no free price point for {BASE_TERRITORY}")
        return False
    body = {
        "data": {
            "type": "appPriceSchedules",
            "relationships": {
                "app": {"data": {"type": "apps", "id": app_id}},
                "baseTerritory": {"data": {"type": "territories", "id": BASE_TERRITORY}},
                "manualPrices": {"data": [{"type": "appPrices", "id": "${free}"}]},
            },
        },
        "included": [{
            "type": "appPrices",
            "id": "${free}",
            "attributes": {"startDate": None},
            "relationships": {"appPricePoint": {"data": {"type": "appPricePoints", "id": point}}},
        }],
    }
    status, payload = meta.http_call("POST", "/appPriceSchedules", body)
    print(f"   POST /appPriceSchedules (free from today): HTTP {status}"
          + ("" if status in (200, 201) else f" - {meta.errors_text(payload)}"))
    if status not in (200, 201):
        return False
    print("   now:")
    base, rows = schedule(app_id)
    show(base, rows)
    current = [row for row in rows if row[1] is None]
    if not current or not all(is_free(row[2]) for row in current):
        print("::error::the new schedule does not read back as free")
        return False
    return True


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apps", required=True, help="Schemes separated by commas")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="Only report the price schedule")
    mode.add_argument("--free", action="store_true", help="Make the app free from today")
    args = parser.parse_args()
    ok = True
    for scheme in [s.strip() for s in args.apps.split(",") if s.strip()]:
        try:
            ok = run(scheme, args.free) and ok
        except RuntimeError as error:
            print(f"   {error}")
            ok = False
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
