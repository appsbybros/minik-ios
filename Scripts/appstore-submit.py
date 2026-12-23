"""Sends a Minik app's App Store version to App Review, or (--check) only reports whether it is ready.

    python3 Scripts/appstore-submit.py --apps MinikPlus --check
    python3 Scripts/appstore-submit.py --apps MinikAmudu --submit

For each app (Xcode scheme) it
- finds the App Store Connect app (SCHEME_BUNDLES) and the App Store version of the app's version in project.yml;
- lists the version's state, its build, the newest processed builds of that version, the in-app purchases and the open
  review submissions;
- with --submit (only when the owner asked for it): attaches the newest processed build of the version when another
  or no build is attached, submits the in-app purchases named by --iaps that are ready to submit (first purchases go
  with the version), creates or reuses the app's review submission, adds the version and submits it. App Store
  Connect's own answer is printed in full, so anything it still needs (age rating, App Privacy, screenshots...) is
  named;
- with --replace-build as well: a version already waiting for review with an older build, or without a purchase
  named by --iaps, is withdrawn from review (its review submission cancelled), then sent again with the newest build,
  the purchases named by --iaps and the purchases that were in review with it. The version loses its place in the
  review queue. The purchases go back to "Ready to Submit" some time after the withdrawal; the script waits for that
  before it adds them, and at the end checks that every one of them is in review (on 22 November 2026 Minik Plus's
  two purchases were "In Review", were not counted as waiting, and the version went to review without them).

It never releases a version (no release requests) and never changes prices, texts or screenshots.
Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY (the .p8 text) and PyJWT with cryptography. Prints no secrets.
"""
import argparse
import importlib.util
import json
import sys
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("appstore_metadata", ROOT / "Scripts" / "appstore-metadata.py")
meta = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(meta)

# READY_FOR_REVIEW: the version is in a review submission that was not sent yet (a draft); it can still be sent.
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY",
            "READY_FOR_REVIEW"}
IN_REVIEW = {"WAITING_FOR_REVIEW", "IN_REVIEW", "PENDING_DEVELOPER_RELEASE", "PROCESSING_FOR_APP_STORE",
             "PENDING_APPLE_RELEASE", "READY_FOR_SALE", "READY_FOR_DISTRIBUTION", "ACCEPTED"}
# In-app purchase states: in a review submission (or past it), and the state a purchase must be in to be added.
IAP_IN_REVIEW = {"WAITING_FOR_REVIEW", "IN_REVIEW"}
IAP_DONE = {"APPROVED", "PENDING_BINARY_APPROVAL"}
IAP_READY = "READY_TO_SUBMIT"


def call(method, path, body=None):
    if "releaseRequest" in path or "phasedRelease" in path:
        raise SystemExit("refused: this script never releases a version")
    if path.startswith("/v2/"):
        # Apple's v2 resources (in-app purchases and their versions) share the host and the key.
        saved = meta.API
        meta.API = saved.rsplit("/v1", 1)[0] + "/v2"
        try:
            return meta.http_call(method, path[len("/v2"):], body)
        finally:
            meta.API = saved
    return meta.http_call(method, path, body)


def get(path):
    status, payload = call("GET", path)
    if status != 200:
        raise RuntimeError(f"GET {path}: HTTP {status}: {meta.errors_text(payload)}")
    return payload


def write(method, path, body):
    status, payload = call(method, path, body)
    ok = status in (200, 201, 204)
    print(f"    {method} {path.split('?')[0]}: HTTP {status}" + ("" if ok else f" - {meta.errors_text(payload)}"))
    if not ok:
        for error in (payload or {}).get("errors", []):
            print("      " + json.dumps({k: error.get(k) for k in ("code", "title", "detail", "source", "meta")}, ensure_ascii=False))
    return ok, payload


def find_app(bundle_id):
    payload = get("/apps?" + urllib.parse.urlencode({"filter[bundleId]": bundle_id}))
    for app in payload.get("data", []):
        if app["attributes"].get("bundleId") == bundle_id:
            return app
    return None


# Age-rating answers that may stay empty: overrides, the Kids age band (only for "Made for Kids") and the info link.
OPTIONAL_AGE_RATING = {"ageRatingOverride", "ageRatingOverrideV2", "koreaAgeRatingOverride", "kidsAgeBand",
                       "developerAgeRatingInfoUrl", "gracRatingClassificationNumber"}
LIVE_INFO_STATES = {"READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "REPLACED_WITH_NEW_INFO"}


def store_page_report(app, version_id):
    """Read-only: the App Store Connect forms a first submission needs besides texts, screenshots and the build.
    Prints which are filled in, never the owner's contact details. App Privacy is not in Apple's API: not reported."""
    app_id = app["id"]
    print(f"   content rights: {app['attributes'].get('contentRightsDeclaration') or 'NOT ANSWERED'}")
    try:
        infos = get(f"/apps/{app_id}/appInfos?limit=10").get("data", [])
        info = next((i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState"))
                     not in LIVE_INFO_STATES), infos[0] if infos else None)
        if info:
            category = get(f"/appInfos/{info['id']}/primaryCategory").get("data")
            print(f"   primary category: {category['id'] if category else 'NOT SET'}")
            rating = (get(f"/appInfos/{info['id']}/ageRatingDeclaration").get("data") or {}).get("attributes") or {}
            open_answers = sorted(k for k, v in rating.items() if v is None and k not in OPTIONAL_AGE_RATING)
            print(f"   age rating: {info['attributes'].get('appStoreAgeRating') or '-'}; "
                  + (f"unanswered: {', '.join(open_answers)}" if open_answers else "every question answered")
                  + (f"; Kids age band {rating['kidsAgeBand']}" if rating.get("kidsAgeBand") else ""))
    except RuntimeError as error:
        print(f"   app information: {error}")
    try:
        schedule = get(f"/apps/{app_id}/appPriceSchedule").get("data") or {}
        prices = get(f"/appPriceSchedules/{schedule.get('id', app_id)}/manualPrices?include=appPricePoint&limit=5")
        points = [p.get("attributes", {}).get("customerPrice") for p in prices.get("included", [])
                  if p.get("type") == "appPricePoints"]
        print(f"   price: {', '.join('free' if float(p or 0) == 0 else p for p in points) if points else 'NOT SET'}")
    except (RuntimeError, ValueError) as error:
        print("   price: NOT SET" if "HTTP 404" in str(error) else f"   price: {error}")
    try:
        detail = (get(f"/appStoreVersions/{version_id}/appStoreReviewDetail").get("data") or {}).get("attributes")
        if detail is None:
            print("   App Review information: NOT FILLED IN")
        else:
            contact = all(detail.get(k) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail"))
            print(f"   App Review information: contact {'complete' if contact else 'INCOMPLETE'}, "
                  f"sign-in required {detail.get('demoAccountRequired')}, notes {len(detail.get('notes') or '')} characters")
    except RuntimeError as error:
        print(f"   App Review information: {error}")


def add_iap_version_item(iap, submission_id):
    """A first purchase goes to review as its own version inside the app's review submission (Apple refuses
    POST /inAppPurchaseSubmissions for it: "has no pending version for submission"). Finds the purchase's
    version that is not approved yet (or creates one) and adds it to the submission. True when Apple accepted."""
    status, payload = call("GET", f"/v2/inAppPurchases/{iap['id']}/versions?limit=50")
    print(f"    GET /v2/inAppPurchases/{iap['id']}/versions: HTTP {status}"
          + ("" if status == 200 else f" - {meta.errors_text(payload)}"))
    if status != 200:
        return False
    versions = payload.get("data", [])
    for v in versions:
        print(f"      purchase version {v['id']}: {v['attributes'].get('state')}")
    done = {"APPROVED", "ACCEPTED", "REPLACED_WITH_NEW_VERSION"}
    editable = next((v for v in versions if v["attributes"].get("state") not in done), None)
    if editable is None:
        ok, created = write("POST", "/inAppPurchaseVersions",
                            {"data": {"type": "inAppPurchaseVersions", "relationships": {
                                "inAppPurchase": {"data": {"type": "inAppPurchases", "id": iap["id"]}}}}})
        if not ok:
            return False
        editable = created["data"]
    ok, _ = write("POST", "/reviewSubmissionItems",
                  {"data": {"type": "reviewSubmissionItems", "relationships": {
                      "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": submission_id}},
                      "inAppPurchaseVersion": {"data": {"type": "inAppPurchaseVersions", "id": editable["id"]}}}}})
    return ok


def add_version_item(submission_id, version_id, tries=20):
    """Adds the app version to the submission. Right after a withdrawal the cancelled submission can still hold
    it for a while (ITEM_PART_OF_ANOTHER_SUBMISSION): then it waits and tries again."""
    import time
    body = {"data": {"type": "reviewSubmissionItems", "relationships": {
        "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": submission_id}},
        "appStoreVersion": {"data": {"type": "appStoreVersions", "id": version_id}}}}}
    for attempt in range(tries):
        ok, payload = write("POST", "/reviewSubmissionItems", body)
        if ok:
            return True
        if "already added to this reviewSubmission" in json.dumps(payload or {}):
            # The item list does not show what each item holds, so a version already in this draft lands here.
            print("    the version is already in this review submission")
            return True
        if "ITEM_PART_OF_ANOTHER_SUBMISSION" not in json.dumps(payload or {}) or attempt == tries - 1:
            return False
        print("    the cancelled review still holds the version; trying again in 15 s")
        time.sleep(15)
    return False


def iap_states(app_id):
    return {p["attributes"].get("productId"): p["attributes"].get("state")
            for p in get(f"/apps/{app_id}/inAppPurchasesV2?limit=50").get("data", [])}


def wait_for_iaps(app_id, product_ids, tries=50):
    """After a withdrawal: waits until none of product_ids is still in review (they return to Ready to Submit)."""
    import time
    states = iap_states(app_id)
    for _ in range(tries):
        busy = {pid: states.get(pid) for pid in product_ids if states.get(pid) in IAP_IN_REVIEW}
        if not busy:
            return states
        time.sleep(6)
        states = iap_states(app_id)
    return states


def wait_for_state(version_id, wanted, tries=40):
    import time
    for _ in range(tries):
        state = get(f"/appStoreVersions/{version_id}")["data"]["attributes"].get("appStoreState")
        if state in wanted:
            return state
        time.sleep(6)
    return state


def iap_offer_report(app_id, iaps):
    """Read-only: the countries where the app and each purchase are offered, and each purchase's price."""
    def countries(ids):
        return f"{len(ids)} countries, Israel {'yes' if 'ISR' in ids else 'NO'}, US {'yes' if 'USA' in ids else 'NO'}"
    try:
        av = get(f"/apps/{app_id}/appAvailabilityV2").get("data")
        rows = get(f"/v2/appAvailabilities/{av['id']}/territoryAvailabilities?limit=200&include=territory").get("data", [])
        ids = sorted(r["relationships"]["territory"]["data"]["id"] for r in rows if r["attributes"].get("available"))
        print(f"   app offered in: {countries(ids)}")
    except Exception as error:
        print(f"   app availability not readable: {error}")
    for p in iaps:
        pid = p["attributes"].get("productId")
        print(f"   purchase {pid}: type {p['attributes'].get('inAppPurchaseType')}, "
              f"family sharing {p['attributes'].get('familySharable')}")
        try:
            av = get(f"/v2/inAppPurchases/{p['id']}/inAppPurchaseAvailability").get("data")
            if not av:
                print("      offered in: NOWHERE (no availability set)")
            else:
                rows = get(f"/inAppPurchaseAvailabilities/{av['id']}/availableTerritories?limit=200").get("data", [])
                print(f"      offered in: {countries(sorted(r['id'] for r in rows))}; "
                      f"new countries automatically {av['attributes'].get('availableInNewTerritories')}")
        except Exception as error:
            print(f"      availability not readable: {error}")
        try:
            schedule = get(f"/v2/inAppPurchases/{p['id']}/iapPriceSchedule?include=baseTerritory").get("data")
            if not schedule:
                print("      price: NONE")
                continue
            base = ((schedule.get("relationships") or {}).get("baseTerritory") or {}).get("data") or {}
            prices = get(f"/inAppPurchasePriceSchedules/{schedule['id']}/manualPrices"
                         "?include=inAppPurchasePricePoint,territory&limit=50")
            points = {i["id"]: i["attributes"].get("customerPrice") for i in prices.get("included", [])
                      if i["type"] == "inAppPurchasePricePoints"}
            shown = []
            for row in prices.get("data", []):
                rel = row.get("relationships", {})
                territory = ((rel.get("territory") or {}).get("data") or {}).get("id")
                point = ((rel.get("inAppPurchasePricePoint") or {}).get("data") or {}).get("id")
                shown.append(f"{territory} {points.get(point)}")
            print(f"      price: base country {base.get('id')}; manual prices: {', '.join(shown) or 'none'}")
        except Exception as error:
            print(f"      price not readable: {error}")


def run(scheme, version, submit, iap_ids=(), replace_build=False):
    bundles = meta.scheme_bundles()
    bundle_id = bundles.get(scheme)
    print(f"== {scheme} ({bundle_id}), version {version}")
    app = find_app(bundle_id)
    if not app:
        print("   no App Store Connect app with this bundle ID")
        return False
    app_id = app["id"]
    versions = get(f"/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=20").get("data", [])
    for v in versions:
        print(f"   version {v['attributes']['versionString']}: {v['attributes'].get('appStoreState')}")
    target = next((v for v in versions if v["attributes"]["versionString"] == version), None)
    if not target:
        print(f"   no App Store version {version}: run the App Store metadata workflow first (it creates it)")
        return False
    state = target["attributes"].get("appStoreState")
    version_id = target["id"]

    builds = get("/builds?" + urllib.parse.urlencode({"filter[app]": app_id, "filter[preReleaseVersion.version]": version,
                                                       "sort": "-uploadedDate", "limit": "5"})).get("data", [])
    for b in builds:
        a = b["attributes"]
        print(f"   build {a.get('version')}: {a.get('processingState')}, uploaded {a.get('uploadedDate')}, "
              f"expired {a.get('expired')}, encryption {a.get('usesNonExemptEncryption')}")
    attached = get(f"/appStoreVersions/{version_id}/build").get("data")
    print(f"   attached build: {attached['attributes'].get('version') if attached else 'none'}")

    iaps = get(f"/apps/{app_id}/inAppPurchasesV2?limit=50").get("data", [])
    for p in iaps:
        print(f"   in-app purchase {p['attributes'].get('productId')}: {p['attributes'].get('state')}")
    submissions = get(f"/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS&limit=20").get("data", [])
    for s in submissions:
        print(f"   review submission {s['id']}: {s['attributes'].get('state')}")
    if not submit:
        store_page_report(app, version_id)
        iap_offer_report(app_id, iaps)

    newest = next((b for b in builds if b["attributes"].get("processingState") == "VALID" and not b["attributes"].get("expired")), None)
    # Purchases that are in review now ("Waiting for Review" or already "In Review"): they go back with the version.
    waiting_iaps = [p for p in iaps if p["attributes"].get("state") in IAP_IN_REVIEW]
    missing_iaps = sorted(p["attributes"].get("productId") for p in iaps
                          if p["attributes"].get("productId") in iap_ids and p["attributes"].get("state") == IAP_READY)
    older_build = bool(newest) and (not attached or attached["id"] != newest["id"])
    if state == "WAITING_FOR_REVIEW" and missing_iaps:
        print(f"   NOTE: version {version} waits for review without: {', '.join(missing_iaps)}")
    if submit and replace_build and state == "WAITING_FOR_REVIEW" and newest and (older_build or missing_iaps):
        open_submission = next((s for s in submissions if s["attributes"].get("state") == "WAITING_FOR_REVIEW"), None)
        if not open_submission:
            print("   no cancellable review submission found")
            return False
        print(f"   withdrawing version {version} (build {attached['attributes'].get('version') if attached else '-'}) "
              f"to send build {newest['attributes'].get('version')}")
        ok, _ = write("PATCH", f"/reviewSubmissions/{open_submission['id']}",
                      {"data": {"type": "reviewSubmissions", "id": open_submission["id"], "attributes": {"canceled": True}}})
        if not ok:
            return False
        state = wait_for_state(version_id, EDITABLE)
        print(f"   version {version} is now {state}")
        iap_ids = set(iap_ids) | {p["attributes"].get("productId") for p in waiting_iaps}
        wait_for_iaps(app_id, iap_ids)
        iaps = get(f"/apps/{app_id}/inAppPurchasesV2?limit=50").get("data", [])
        for p in iaps:
            print(f"   in-app purchase {p['attributes'].get('productId')}: {p['attributes'].get('state')}")
        stuck = sorted(p["attributes"].get("productId") for p in iaps
                       if p["attributes"].get("productId") in iap_ids and p["attributes"].get("state") in IAP_IN_REVIEW)
        if stuck:
            print(f"::error::still in the cancelled review, not added again: {', '.join(stuck)}. Run submit again "
                  "(without replace_build) once they show Ready to Submit.")
            return False
        submissions = get(f"/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS&limit=20").get("data", [])
    if state in IN_REVIEW:
        print(f"   version {version} is already {state}: nothing to submit")
        return True
    if not submit:
        return True
    if state not in EDITABLE:
        print(f"   version {version} is {state}: it cannot be submitted")
        return False

    if not newest:
        print("   no processed build of this version yet: try again when TestFlight has processed the upload")
        return False
    if newest["attributes"].get("usesNonExemptEncryption") is None:
        # The apps declare ITSAppUsesNonExemptEncryption = false; set it on the build if App Store Connect has none.
        write("PATCH", f"/builds/{newest['id']}", {"data": {"type": "builds", "id": newest["id"],
                                                             "attributes": {"usesNonExemptEncryption": False}}})
    if not attached or attached["id"] != newest["id"]:
        ok, _ = write("PATCH", f"/appStoreVersions/{version_id}/relationships/build",
                      {"data": {"type": "builds", "id": newest["id"]}})
        if not ok:
            return False

    open_states = {"READY_FOR_REVIEW", "UNRESOLVED_ISSUES"}
    submission = next((s for s in submissions if s["attributes"].get("state") in open_states), None)
    if submission is None:
        ok, payload = write("POST", "/reviewSubmissions",
                            {"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"},
                                      "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})
        if not ok:
            return False
        submission = payload["data"]
    submission_id = submission["id"]
    items = get(f"/reviewSubmissions/{submission_id}/items?limit=50").get("data", [])
    has_version = False
    for item in items:
        rel = (item.get("relationships") or {}).get("appStoreVersion", {}).get("data")
        if rel and rel.get("id") == version_id:
            has_version = True
    if not has_version:
        if not add_version_item(submission_id, version_id):
            return False
    # A first non-consumable must go to review together with a version: it is added once the version is in the
    # submission (Apple: STATE_ERROR.FIRST_NON_CONSUMABLE_MUST_BE_SUBMITTED_ON_VERSION otherwise).
    for p in iaps:
        if p["attributes"].get("state") == "READY_TO_SUBMIT" and p["attributes"].get("productId") in iap_ids:
            added, _ = write("POST", "/inAppPurchaseSubmissions",
                             {"data": {"type": "inAppPurchaseSubmissions",
                                       "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": p["id"]}}}}})
            if not added:
                print("    trying the purchase's own version in the review submission instead")
                added = add_iap_version_item(p, submission_id)
            if not added:
                # Sending the version without its purchase is what must not happen: stop before submitting.
                print(f"::error::could not add {p['attributes'].get('productId')}; the version was not submitted")
                return False
    ok, payload = write("PATCH", f"/reviewSubmissions/{submission_id}",
                        {"data": {"type": "reviewSubmissions", "id": submission_id, "attributes": {"submitted": True}}})
    if ok:
        print(f"   SUBMITTED: {scheme} {version} is now {payload['data']['attributes'].get('state')}")
        # Every purchase named by --iaps (and every one that was in review before a withdrawal) must now be in review.
        import time
        for _ in range(10):
            states = iap_states(app_id)
            # --iaps can name purchases of several apps: only this app's own purchases count here.
            left_out = sorted(pid for pid in iap_ids if pid in states and states[pid] not in IAP_IN_REVIEW | IAP_DONE)
            if not left_out:
                break
            time.sleep(6)
        for pid in sorted(pid for pid in iap_ids if pid in states):
            print(f"   in-app purchase {pid}: {states.get(pid)}")
        if left_out:
            print(f"::error::sent to review WITHOUT these purchases: {', '.join(left_out)}")
            return False
    return ok


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apps", required=True, help="Schemes separated by commas")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--check", action="store_true", help="Only report (reads App Store Connect)")
    mode.add_argument("--submit", action="store_true", help="Attach the newest build and send the version to App Review")
    parser.add_argument("--iaps", default="", help="Product IDs of in-app purchases to submit with the version, commas")
    parser.add_argument("--replace-build", action="store_true",
                        help="Withdraw a version waiting for review with an older build and send the newest build")
    args = parser.parse_args()
    versions = meta.app_versions()
    ok = True
    for scheme in [s.strip() for s in args.apps.split(",") if s.strip()]:
        if scheme not in versions:
            print(f"== {scheme}: not in project.yml")
            ok = False
            continue
        try:
            iap_ids = {i.strip() for i in args.iaps.split(",") if i.strip()}
            ok = run(scheme, versions[scheme], args.submit, iap_ids, args.replace_build) and ok
        except RuntimeError as error:
            print(f"   {error}")
            ok = False
    print("Nothing was released; App Review decides, and the owner releases (or automatic release applies).")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
