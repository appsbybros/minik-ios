"""Creates and fills in an app's auto-renewable subscription in App Store Connect from appstore/subscriptions/<Scheme>.json:
the subscription group and its names, the subscription (product ID, length, reference name, Family Sharing, review
note), its store name and description per language, its availability (every territory, and new ones), its App Review
screenshot (appstore/subscriptions/<Scheme>-review.png, when it exists), and with the options below its price, its
offer codes and a check of the one-time purchase's price. Minik Plus's monthly plan (owner, 24 December 2026).

    python3 Scripts/appstore-subscription.py --check-only --app MinikPlus      (offline: checks the file, needs no key)
    python3 Scripts/appstore-subscription.py --app MinikPlus --dry-run --price 29.90 --codes --once-price 199.00
    python3 Scripts/appstore-subscription.py --app MinikPlus --price 29.90 --codes --once-price 199.00

--price 29.90     the owner's monthly price in Israel (shekels). Israel is the base: its price point of that amount
                  (or, when Apple has none, the closest one), and in every other territory the price point Apple
                  equalizes it to (as App Store Connect does when a base country is chosen). Only when the
                  subscription has no price yet: an existing price is reported, never changed.
--codes           the offer codes of the file: each a free period of the plan (FREE_TRIAL), with its custom code
                  (e.g. MINIK7) and a few one-time codes. Never twice: existing ones are reported. The one-time codes'
                  values are never read (this repository's logs are public): the owner downloads them in App Store
                  Connect. After a free period the plan renews at the monthly price unless it is cancelled.
--once-price 199  the one-time purchase's (oneTimeProductId) price in Israel: reported, and set (Israel as the base,
                  Apple deriving the other countries) only when it differs from that amount.

It never deletes anything and never submits anything: the guard refuses every submission, review and release
endpoint, every delete, and reading one-time code values. The owner adds the subscription to the app version for
review. --dry-run reads App Store Connect and prints every change without making one.
Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY (the .p8 text) and PyJWT with cryptography. Prints no secret values.
"""
import argparse
import datetime
import hashlib
import importlib.util
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SUBSCRIPTION_ROOT = ROOT / "appstore" / "subscriptions"
_spec = importlib.util.spec_from_file_location("appstore_iap", ROOT / "Scripts" / "appstore-iap.py")
iap = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(iap)

HOST = iap.HOST
Refused = iap.Refused
errors_text = iap.errors_text
q = iap.q
PERIODS = {"ONE_WEEK", "ONE_MONTH", "TWO_MONTHS", "THREE_MONTHS", "SIX_MONTHS", "ONE_YEAR"}
DURATIONS = {"THREE_DAYS", "ONE_WEEK", "TWO_WEEKS", "ONE_MONTH", "TWO_MONTHS", "THREE_MONTHS", "SIX_MONTHS", "ONE_YEAR"}
# App Store Connect's limits for a subscription and its group.
LIMITS = {"referenceName": 64, "name": 30, "description": 45, "reviewNote": 4000, "groupName": 75}
BASE_TERRITORY = "ISR"
# A file may name another base country for --price ("priceBaseTerritory": "USA" for an owner price in US dollars,
# Basketball 2026-12-29); its currency sign, for the messages.
BASE_TERRITORIES = {"ISR": ("Israel", "₪"), "USA": ("the US", "US$")}
# Offer codes: who may redeem them (new and lapsed subscribers), and for how long the codes work.
CUSTOMER_ELIGIBILITIES = ["NEW", "EXPIRED"]
CODE_LIFETIME_DAYS = 179
# Apple makes one-time codes in batches of 500 to 25,000, and custom and one-time codes only for an approved
# subscription of an app on the App Store (HTTP 409 "parent Subscription is not approved" before).
ONE_TIME_CODES = (500, 25000)
CODES_NEED_STATE = "APPROVED"


# ---- The settings file --------------------------------------------------------------------------------------------

def load_config(scheme, root=SUBSCRIPTION_ROOT):
    path = root / f"{scheme}.json"
    if not path.exists():
        raise SystemExit(f"{path} does not exist")
    return json.loads(path.read_text(encoding="utf-8"))


def check_config(config):
    """Problems in the settings file, as sentences (empty when it is fine)."""
    problems = []
    for key in ("bundleId", "productId", "referenceName", "period", "reviewNote", "localizations", "group"):
        if not config.get(key):
            problems.append(f"{key} is missing")
    if config.get("priceBaseTerritory", BASE_TERRITORY) not in BASE_TERRITORIES:
        problems.append(f"priceBaseTerritory must be one of {', '.join(sorted(BASE_TERRITORIES))}")
    if config.get("period") and config["period"] not in PERIODS:
        problems.append(f"period {config['period']} is not one of {', '.join(sorted(PERIODS))}")
    if re.search(r'"price"|"prices"|"customerPrice"', json.dumps(config), re.I):
        problems.append("a price does not belong in this file: it is passed with --price")
    for key in ("productId", "oneTimeProductId"):
        value = config.get(key) or ""
        if value and not re.fullmatch(r"[A-Za-z0-9._]+", value):
            problems.append(f"{key} {value} may only use letters, digits, dots and underscores")
    for key in ("referenceName", "reviewNote"):
        if len(config.get(key) or "") > LIMITS[key]:
            problems.append(f"{key} has {len(config[key])} characters, more than {LIMITS[key]}")
    group = config.get("group") or {}
    if not group.get("referenceName"):
        problems.append("group.referenceName is missing")
    for locale, texts in (group.get("localizations") or {}).items():
        name = (texts or {}).get("name") or ""
        if not name.strip():
            problems.append(f"group {locale} name is empty")
        elif len(name) > LIMITS["groupName"]:
            problems.append(f"group {locale} name has {len(name)} characters, more than {LIMITS['groupName']}")
    locales = config.get("localizations") or {}
    if "en-US" not in locales:
        problems.append("localizations need en-US")
    if set(group.get("localizations") or {}) != set(locales):
        problems.append("the group and the subscription need the same languages")
    for locale, texts in locales.items():
        for key in ("name", "description"):
            value = (texts or {}).get(key) or ""
            if not value.strip():
                problems.append(f"{locale} {key} is empty")
            elif len(value) > LIMITS[key]:
                problems.append(f"{locale} {key} has {len(value)} characters, more than {LIMITS[key]}")
    names, customs = set(), set()
    for offer in config.get("offerCodes") or []:
        name = offer.get("name") or ""
        if not name.strip() or name in names:
            problems.append(f"offer code name {name!r} is empty or used twice")
        names.add(name)
        if offer.get("duration") not in DURATIONS:
            problems.append(f"offer code {name}: duration {offer.get('duration')} is not one of {', '.join(sorted(DURATIONS))}")
        custom = offer.get("customCode") or ""
        if custom and (not re.fullmatch(r"[A-Z0-9]{6,64}", custom) or custom in customs):
            problems.append(f"offer code {name}: custom code {custom} needs 6 to 64 capital letters or digits, once")
        customs.add(custom)
        count = offer.get("customCodeCount", 0)
        if not isinstance(count, int) or count < 0 or count > 1000000:
            problems.append(f"offer code {name}: customCodeCount must be a whole number from 0 to 1000000")
        count = offer.get("oneTimeCodeCount", 0)
        if not isinstance(count, int) or not (count == 0 or ONE_TIME_CODES[0] <= count <= ONE_TIME_CODES[1]):
            problems.append(f"offer code {name}: oneTimeCodeCount must be 0 or from {ONE_TIME_CODES[0]} to {ONE_TIME_CODES[1]}")
        if custom and not offer.get("customCodeCount"):
            problems.append(f"offer code {name}: a custom code needs customCodeCount")
    return problems


def project_setting(scheme, setting, project=ROOT / "project.yml"):
    """A build setting of the scheme's target in project.yml (e.g. MINIK_MONTHLY_PRODUCT_IDENTIFIER), if any."""
    text = project.read_text(encoding="utf-8")
    start = re.search(rf"^  {re.escape(scheme)}:\s*$", text, re.M)
    if not start:
        return None
    following = re.search(r"^  \S", text[start.end():], re.M)
    block = text[start.end(): start.end() + following.start()] if following else text[start.end():]
    match = re.search(rf"^\s+{re.escape(setting)}:\s*\"?([A-Za-z0-9._]+)\"?\s*$", block, re.M)
    return match.group(1) if match else None


# ---- The App Store Connect API, with the guard ------------------------------------------------------------------

# Never: submissions, reviews, releases, the one-time code values (logs are public), any other app edit.
FORBIDDEN_PATH = re.compile(r"submi|releaseRequest|phasedRelease|reviewDetail|customerReview|/values\b", re.I)
SUBSCRIPTION_WRITES = [
    ("POST", r"/v1/subscriptionGroups", {"referenceName"}),
    ("POST", r"/v1/subscriptionGroupLocalizations", {"name", "locale"}),
    ("PATCH", r"/v1/subscriptionGroupLocalizations/[\w-]+", {"name"}),
    ("POST", r"/v1/subscriptions", {"name", "productId", "familySharable", "subscriptionPeriod", "reviewNote", "groupLevel"}),
    ("PATCH", r"/v1/subscriptions/[\w-]+", {"name", "reviewNote", "familySharable"}),
    ("POST", r"/v1/subscriptionLocalizations", {"name", "locale", "description"}),
    ("PATCH", r"/v1/subscriptionLocalizations/[\w-]+", {"name", "description"}),
    ("POST", r"/v1/subscriptionAvailabilities", {"availableInNewTerritories"}),
    ("POST", r"/v1/subscriptionAppStoreReviewScreenshots", {"fileName", "fileSize"}),
    ("PATCH", r"/v1/subscriptionAppStoreReviewScreenshots/[\w-]+", {"uploaded", "sourceFileChecksum"}),
]
PRICE_WRITES = [("POST", r"/v1/subscriptionPrices", {"startDate", "preserveCurrentPrice"})]
CODE_WRITES = [
    ("POST", r"/v1/subscriptionOfferCodes",
     {"name", "customerEligibilities", "offerEligibility", "duration", "offerMode", "numberOfPeriods"}),
    ("POST", r"/v1/subscriptionOfferCodeOneTimeUseCodes", {"numberOfCodes", "expirationDate"}),
    ("POST", r"/v1/subscriptionOfferCodeCustomCodes", {"customCode", "numberOfCodes", "expirationDate"}),
]
ONCE_PRICE_WRITES = [("POST", r"/v1/inAppPurchasePriceSchedules", set())]


def check_request(method, path, body=None, prices=False, codes=False, once_price=False):
    method = method.upper()
    bare = path.split("?", 1)[0]
    if not re.match(r"^/v[12]/", bare) or "//" in bare or ".." in bare or "://" in path:
        raise Refused(f"{method} {path}: not a plain App Store Connect API path")
    if FORBIDDEN_PATH.search(bare):
        raise Refused(f"{method} {path}: this script never submits, releases or reads one-time code values")
    if body is not None and re.search(r'"(submitted|submit)"\s*:', json.dumps(body), re.I):
        raise Refused(f"{method} {path}: the body asks for a submission")
    if method == "GET":
        return
    allowed = SUBSCRIPTION_WRITES + (PRICE_WRITES if prices else []) + (CODE_WRITES if codes else []) \
        + (ONCE_PRICE_WRITES if once_price else [])
    for allowed_method, pattern, attributes in allowed:
        if method == allowed_method and re.fullmatch(pattern, bare):
            data = (body or {}).get("data")
            sent = set(data.get("attributes", {})) if isinstance(data, dict) else set()
            extra = sent - attributes
            if extra:
                raise Refused(f"{method} {path}: may not set {', '.join(sorted(extra))}")
            if bare == "/v1/subscriptionOfferCodes" and data["attributes"].get("offerMode") != "FREE_TRIAL":
                raise Refused(f"{method} {path}: only free-trial offer codes")
            return
    raise Refused(f"{method} {path}: not one of the subscription edits this script may make with these options")


class Asc(iap.Asc):
    def __init__(self, dry_run, transport=None, price=None, codes=False, once_price=None):
        super().__init__(dry_run, transport=transport)
        self.monthly_price = price      # "29.90" shekels, or None: no price request at all
        self.codes = codes
        self.once_price = once_price    # "199.00" shekels, or None
        self.report = []                # ids, prices and codes, for the end of the output
        self.base_territory = BASE_TERRITORY    # the file's priceBaseTerritory (fill)

    def _check(self, method, path, body=None):
        check_request(method, path, body, prices=self.monthly_price is not None, codes=self.codes,
                      once_price=self.once_price is not None)

    def get(self, path):
        self._check("GET", path)
        return self.transport("GET", path, None)

    def write(self, what, method, path, body=None):
        self._check(method, path, body)
        if self.dry_run:
            self.done.append("would " + what)
            return None
        status, payload = self.transport(method.upper(), path, body)
        if status not in (200, 201, 204):
            self.errors.append(f"{what}: HTTP {status}: {errors_text(payload)}")
            return False
        self.done.append(what)
        return payload or {}

    def send(self, method, path, body=None):
        """A write that is counted, not listed (one price per territory): (status, payload), or None in a dry run."""
        self._check(method, path, body)
        if self.dry_run:
            return None
        return self.transport(method.upper(), path, body)


def amount(point):
    try:
        return float((point.get("attributes") or {}).get("customerPrice"))
    except (TypeError, ValueError):
        return None


def closest_point(points, wanted):
    """The price point of exactly `wanted`, else the closest one; (point, exact)."""
    priced = [p for p in points if amount(p) is not None]
    if not priced:
        return None, False
    best = min(priced, key=lambda p: (abs(amount(p) - wanted), amount(p)))
    return best, abs(amount(best) - wanted) < 0.001


# ---- Filling in the subscription ---------------------------------------------------------------------------------

def find_app(asc, bundle_id):
    status, payload = asc.get(f"/v1/apps?filter[bundleId]={q(bundle_id)}&fields[apps]=bundleId,name")
    apps = [a for a in payload.get("data", []) if a["attributes"].get("bundleId") == bundle_id] if status == 200 else []
    if not apps:
        asc.errors.append(f"no App Store Connect app with bundle ID {bundle_id} (HTTP {status}: "
                          f"{errors_text(payload) if status != 200 else 'none'})")
        return None
    return apps[0]["id"]


def sync_localizations(asc, what, list_path, create_path, kind, relationship, owner_id, wanted, fields):
    status, current = asc.get_all(list_path)
    if status != 200:
        asc.errors.append(f"could not read the {what} localizations: HTTP {status}: {errors_text(current)}")
        return
    current = {c["attributes"]["locale"]: c for c in current}
    for locale, texts in wanted.items():
        texts = {k: texts[k] for k in fields}
        if locale in current:
            have = current[locale]["attributes"]
            change = {k: v for k, v in texts.items() if (have.get(k) or "") != v}
            if change:
                asc.write(f"{what} {locale}: " + "; ".join(f"{k} = {v}" for k, v in change.items()), "PATCH",
                          f"{create_path}/{current[locale]['id']}",
                          {"data": {"type": kind, "id": current[locale]["id"], "attributes": change}})
            else:
                asc.skipped.append(f"{what} {locale}: already up to date")
        else:
            asc.write(f"{what} {locale}: add " + "; ".join(f"{k} = {v}" for k, v in texts.items()), "POST", create_path,
                      {"data": {"type": kind, "attributes": {"locale": locale, **texts},
                                "relationships": {relationship[0]: {"data": {"type": relationship[1], "id": owner_id}}}}})


def fill(asc, config, screenshot=None):
    app_id = find_app(asc, config["bundleId"])
    if not app_id:
        return
    print(f"App {app_id} ({config['bundleId']}), subscription {config['productId']}")
    asc.base_territory = config.get("priceBaseTerritory") or BASE_TERRITORY
    # First, as it needs nothing new (a dry run reads it too): the one-time purchase's price.
    if asc.once_price is not None and config.get("oneTimeProductId"):
        check_once_price(asc, app_id, config["oneTimeProductId"])

    # The subscription group.
    group_config = config["group"]
    status, groups = asc.get_all(f"/v1/apps/{app_id}/subscriptionGroups?limit=50")
    if status != 200:
        asc.errors.append(f"could not list the subscription groups: HTTP {status}: {errors_text(groups)}")
        return
    group = next((g for g in groups if g["attributes"].get("referenceName") == group_config["referenceName"]), None)
    if group is None:
        created = asc.write(f"create the subscription group \"{group_config['referenceName']}\"", "POST",
                            "/v1/subscriptionGroups",
                            {"data": {"type": "subscriptionGroups",
                                      "attributes": {"referenceName": group_config["referenceName"]},
                                      "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})
        if not created:
            if created is None:
                dry_run_rest(asc, config, screenshot, group_too=True)
            return
        group = created["data"]
    else:
        asc.skipped.append(f"subscription group \"{group_config['referenceName']}\" exists ({group['id']})")
    group_id = group["id"]
    asc.report.append(f"subscription group \"{group_config['referenceName']}\": {group_id}")
    sync_localizations(asc, "group", f"/v1/subscriptionGroups/{group_id}/subscriptionGroupLocalizations?limit=50",
                       "/v1/subscriptionGroupLocalizations", "subscriptionGroupLocalizations",
                       ("subscriptionGroup", "subscriptionGroups"), group_id, group_config["localizations"], ("name",))

    # The subscription.
    status, items = asc.get_all(f"/v1/subscriptionGroups/{group_id}/subscriptions?limit=50")
    if status != 200:
        asc.errors.append(f"could not list the group's subscriptions: HTTP {status}: {errors_text(items)}")
        return
    found = next((s for s in items if s["attributes"].get("productId") == config["productId"]), None)
    wanted = {"name": config["referenceName"], "reviewNote": config["reviewNote"],
              "familySharable": bool(config.get("familySharable"))}
    if found is None:
        created = asc.write(f"create the {config['period']} subscription {config['productId']} ({config['referenceName']}, "
                            f"Family Sharing {'on' if wanted['familySharable'] else 'off'}, level 1, review note)",
                            "POST", "/v1/subscriptions",
                            {"data": {"type": "subscriptions",
                                      "attributes": {"productId": config["productId"], "subscriptionPeriod": config["period"],
                                                     "groupLevel": 1, **wanted},
                                      "relationships": {"group": {"data": {"type": "subscriptionGroups", "id": group_id}}}}})
        if not created:
            if created is None:
                dry_run_rest(asc, config, screenshot, group_too=False)
            return
        subscription = created["data"]
    else:
        subscription = found
        attributes = subscription["attributes"]
        print(f"Exists: {subscription['id']}, state {attributes.get('state')}, period {attributes.get('subscriptionPeriod')}")
        if attributes.get("subscriptionPeriod") and attributes["subscriptionPeriod"] != config["period"]:
            asc.errors.append(f"its length is {attributes['subscriptionPeriod']}, not {config['period']}; change it by hand")
        if attributes.get("familySharable") and not wanted["familySharable"]:
            asc.errors.append("Family Sharing is on and can no longer be turned off")
        change = {k: v for k, v in wanted.items() if attributes.get(k) != v}
        if change.get("familySharable") is False:
            change.pop("familySharable")
        if change:
            asc.write("update " + ", ".join(sorted(change)), "PATCH", f"/v1/subscriptions/{subscription['id']}",
                      {"data": {"type": "subscriptions", "id": subscription["id"], "attributes": change}})
        else:
            asc.skipped.append("reference name, Family Sharing and review note already up to date")
    sub_id = subscription["id"]
    asc.report.append(f"subscription {config['productId']}: {sub_id}")

    sync_localizations(asc, "subscription", f"/v1/subscriptions/{sub_id}/subscriptionLocalizations?limit=50",
                       "/v1/subscriptionLocalizations", "subscriptionLocalizations",
                       ("subscription", "subscriptions"), sub_id, config["localizations"], ("name", "description"))

    territories = sync_availability(asc, sub_id)
    sync_screenshot(asc, sub_id, screenshot)
    sync_price(asc, sub_id, territories)
    if asc.codes:
        sync_offer_codes(asc, sub_id, config, territories, subscription["attributes"].get("state"))
    asc.owner.append("on the app version's page, under In-App Purchases and Subscriptions, select the subscription so it "
                     "is reviewed with the app (a first subscription goes with a new app version)")


def dry_run_rest(asc, config, screenshot, group_too):
    """In a dry run nothing new exists, so what would follow is listed from the file."""
    if group_too:
        for locale, texts in config["group"]["localizations"].items():
            asc.done.append(f"would group {locale}: add name = {texts['name']}")
        asc.done.append(f"would create the {config['period']} subscription {config['productId']} ({config['referenceName']})")
    for locale, texts in config["localizations"].items():
        asc.done.append(f"would subscription {locale}: add name = {texts['name']}; description = {texts['description']}")
    asc.done.append("would make it available in every territory, and in new ones")
    if screenshot:
        asc.done.append(f"would upload the App Review screenshot {screenshot.name}")
    if asc.monthly_price:
        place, sign = BASE_TERRITORIES[asc.base_territory]
        asc.done.append(f"would set the price: {sign}{asc.monthly_price} in {place} (base), Apple's equalized price elsewhere")
    if asc.codes:
        for offer in config.get("offerCodes") or []:
            asc.done.append(f"would create the offer code \"{offer['name']}\" ({offer['duration']} free); its custom "
                            f"code {offer.get('customCode')} and {offer.get('oneTimeCodeCount', 0)} one-time codes "
                            "only once Apple has approved the subscription")


def sync_availability(asc, sub_id):
    """Makes it available everywhere when it has no availability yet; returns its territory IDs."""
    status, territories = asc.get_all("/v1/territories?limit=200")
    all_ids = [t["id"] for t in territories] if status == 200 else []
    if status != 200:
        asc.errors.append(f"could not list the territories: HTTP {status}")
    status, availability = asc.get(f"/v1/subscriptions/{sub_id}/subscriptionAvailability")
    if status == 200 and availability.get("data"):
        status, available = asc.get_all(f"/v1/subscriptionAvailabilities/{availability['data']['id']}/availableTerritories?limit=200")
        ids = [t["id"] for t in available] if status == 200 else all_ids
        asc.skipped.append(f"availability already set ({len(ids)} territories; change it in App Store Connect if needed)")
        return ids
    if all_ids:
        asc.write(f"make it available in all {len(all_ids)} territories, and in new ones", "POST",
                  "/v1/subscriptionAvailabilities",
                  {"data": {"type": "subscriptionAvailabilities", "attributes": {"availableInNewTerritories": True},
                            "relationships": {"subscription": {"data": {"type": "subscriptions", "id": sub_id}},
                                              "availableTerritories": {"data": [{"type": "territories", "id": t}
                                                                                for t in all_ids]}}}})
    return all_ids


def sync_screenshot(asc, sub_id, screenshot):
    status, shot = asc.get(f"/v1/subscriptions/{sub_id}/appStoreReviewScreenshot")
    has_shot = status == 200 and shot.get("data")
    if not screenshot:
        if not has_shot:
            asc.owner.append("add the App Review screenshot (the window with the monthly plan) on the subscription's page")
        return
    digest = hashlib.md5(screenshot.read_bytes()).hexdigest()
    if has_shot and shot["data"]["attributes"].get("sourceFileChecksum") == digest:
        asc.skipped.append("App Review screenshot already uploaded")
        return
    if has_shot:
        asc.owner.append("a different App Review screenshot is already there; replace it by hand if needed")
        return
    size = screenshot.stat().st_size
    created = asc.write(f"upload the App Review screenshot {screenshot.name} ({iap.png_size(screenshot)})", "POST",
                        "/v1/subscriptionAppStoreReviewScreenshots",
                        {"data": {"type": "subscriptionAppStoreReviewScreenshots",
                                  "attributes": {"fileName": screenshot.name, "fileSize": size},
                                  "relationships": {"subscription": {"data": {"type": "subscriptions", "id": sub_id}}}}})
    if not created:
        return
    data = created["data"]
    raw = screenshot.read_bytes()
    for operation in data["attributes"].get("uploadOperations") or []:
        problem = iap.put_chunk(operation, raw[operation["offset"]: operation["offset"] + operation["length"]])
        if problem:
            asc.errors.append(f"screenshot upload: {problem}")
            return
    asc.write("commit the App Review screenshot", "PATCH", f"/v1/subscriptionAppStoreReviewScreenshots/{data['id']}",
              {"data": {"type": "subscriptionAppStoreReviewScreenshots", "id": data["id"],
                        "attributes": {"uploaded": True, "sourceFileChecksum": digest}}})


def price_rows(asc, sub_id):
    """The subscription's current prices: [(territory, customerPrice)]; None when they cannot be read."""
    status, payload = asc.get(f"/v1/subscriptions/{sub_id}/prices?include=territory,subscriptionPricePoint"
                              f"&fields[subscriptionPricePoints]=customerPrice&limit=200")
    if status != 200:
        asc.errors.append(f"could not read the subscription's prices: HTTP {status}: {errors_text(payload)}")
        return None
    points = {i["id"]: i for i in payload.get("included") or [] if i.get("type") == "subscriptionPricePoints"}
    rows = []
    for price in payload.get("data") or []:
        rel = price.get("relationships") or {}
        territory = ((rel.get("territory") or {}).get("data") or {}).get("id")
        point = points.get(((rel.get("subscriptionPricePoint") or {}).get("data") or {}).get("id"))
        rows.append((territory, (point or {}).get("attributes", {}).get("customerPrice")))
    return rows


def sync_price(asc, sub_id, territories):
    rows = price_rows(asc, sub_id)
    if rows is None:
        return
    if rows:
        shown = {t: p for t, p in rows if t in ("ISR", "USA")}
        asc.skipped.append(f"a price is set in {len(rows)} territories (Israel {shown.get('ISR')}, US {shown.get('USA')}; "
                           "not changed by this script)")
        asc.report.append(f"prices: Israel ₪{shown.get('ISR')}, US ${shown.get('USA')} ({len(rows)} territories)")
        return
    if not asc.monthly_price:
        asc.owner.append("set the price (run again with --price)")
        return
    wanted = float(asc.monthly_price)
    base_territory = asc.base_territory
    place, sign = BASE_TERRITORIES[base_territory]
    status, points = asc.get_all(f"/v1/subscriptions/{sub_id}/pricePoints?filter[territory]={base_territory}"
                                 f"&fields[subscriptionPricePoints]=customerPrice,proceeds&limit=200")
    if status != 200:
        asc.errors.append(f"could not read the price points of {place}: HTTP {status}: {errors_text(points)}")
        return
    base, exact = closest_point(points, wanted)
    if base is None:
        asc.errors.append(f"Apple listed no price point in {place}")
        return
    if not exact:
        asc.skipped.append(f"Apple has no price point of {sign}{asc.monthly_price} in {place}; the closest is "
                           f"{sign}{base['attributes']['customerPrice']}")
    status, equal = asc.get_all(f"/v1/subscriptionPricePoints/{base['id']}/equalizations?include=territory"
                                f"&fields[subscriptionPricePoints]=customerPrice,territory&limit=200")
    if status != 200:
        asc.errors.append(f"could not read Apple's equalized prices: HTTP {status}: {errors_text(equal)}")
        return
    by_territory = {base_territory: base}
    for point in equal:
        territory = (((point.get("relationships") or {}).get("territory") or {}).get("data") or {}).get("id")
        if territory and territory != base_territory:
            by_territory[territory] = point
    wanted_territories = [t for t in territories if t in by_territory] or list(by_territory)
    missing = sorted(set(territories) - set(by_territory))
    if missing:
        asc.errors.append(f"Apple gave no equalized price for {', '.join(missing)}")
    us = by_territory.get("USA")
    us_price = us["attributes"].get("customerPrice") if us else "?"
    order = ([base_territory] if base_territory in wanted_territories else []) + \
        sorted(t for t in wanted_territories if t != base_territory)
    sent, failures = 0, []
    for territory in order:
        result = asc.send("POST", "/v1/subscriptionPrices",
                          {"data": {"type": "subscriptionPrices",
                                    "attributes": {"startDate": None, "preserveCurrentPrice": False},
                                    "relationships": {"subscription": {"data": {"type": "subscriptions", "id": sub_id}},
                                                      "territory": {"data": {"type": "territories", "id": territory}},
                                                      "subscriptionPricePoint": {"data": {"type": "subscriptionPricePoints",
                                                                                          "id": by_territory[territory]["id"]}}}}})
        if result is None or result[0] in (200, 201, 204):
            sent += 1
            continue
        failures.append(f"price in {territory}: HTTP {result[0]}: {errors_text(result[1])}")
        if territory == base_territory or len(failures) >= 5:
            failures.append("stopped setting prices after these failures")
            break
    asc.errors.extend(failures)
    israel = by_territory.get("ISR")
    israel_price = israel["attributes"].get("customerPrice") if israel else "?"
    summary = (f"the price: {sign}{base['attributes']['customerPrice']} in {place} (the base), Apple's equalized price in "
               f"the other territories (Israel ₪{israel_price}, US ${us_price}); {sent} of {len(order)} territories")
    asc.done.append(("would set " if asc.dry_run else "set ") + summary)
    asc.report.append(f"prices: {place} {sign}{base['attributes']['customerPrice']} (base), Israel ₪{israel_price}, "
                      f"US ${us_price} ({sent} territories)")


def sync_offer_codes(asc, sub_id, config, territories, state):
    """The offers (free periods) at once; their custom and one-time codes once Apple has approved the subscription."""
    codes_allowed = state == CODES_NEED_STATE
    status, existing = asc.get_all(f"/v1/subscriptions/{sub_id}/offerCodes?limit=50")
    if status != 200:
        asc.errors.append(f"could not list the offer codes: HTTP {status}: {errors_text(existing)}")
        return
    by_name = {o["attributes"].get("name"): o for o in existing}
    expires = (datetime.date.today() + datetime.timedelta(days=CODE_LIFETIME_DAYS)).isoformat()
    for offer in config.get("offerCodes") or []:
        name = offer["name"]
        code = by_name.get(name)
        if code is None:
            local_prices = [f"${{price-{t.lower()}}}" for t in territories]
            created = asc.write(f"create the offer code \"{name}\" ({offer['duration']} free, then the monthly price)",
                                "POST", "/v1/subscriptionOfferCodes",
                                {"data": {"type": "subscriptionOfferCodes",
                                          "attributes": {"name": name, "customerEligibilities": CUSTOMER_ELIGIBILITIES,
                                                         "offerEligibility": "REPLACE_INTRO_OFFERS",
                                                         "duration": offer["duration"], "offerMode": "FREE_TRIAL",
                                                         "numberOfPeriods": 1},
                                          "relationships": {"subscription": {"data": {"type": "subscriptions", "id": sub_id}},
                                                            "prices": {"data": [{"type": "subscriptionOfferCodePrices", "id": i}
                                                                                for i in local_prices]}}},
                                 "included": [{"type": "subscriptionOfferCodePrices", "id": i,
                                               "relationships": {"territory": {"data": {"type": "territories", "id": t}}}}
                                              for i, t in zip(local_prices, territories)]})
            if not created:
                if created is None:
                    if offer.get("oneTimeCodeCount"):
                        asc.done.append(f"would add {offer['oneTimeCodeCount']} one-time codes to \"{name}\" (until {expires})")
                    if offer.get("customCode"):
                        asc.done.append(f"would add the custom code {offer['customCode']} to \"{name}\" "
                                        f"({offer['customCodeCount']} redemptions, until {expires})")
                continue
            code = created["data"]
        else:
            asc.skipped.append(f"offer code \"{name}\" exists ({code['id']})")
        code_id = code["id"]
        asc.report.append(f"offer code \"{name}\" ({offer['duration']} free): {code_id}")
        if not codes_allowed:
            asc.skipped.append(f"\"{name}\": its custom code {offer.get('customCode')} and "
                               f"{offer.get('oneTimeCodeCount', 0)} one-time codes wait until Apple approves the "
                               f"subscription (it is {state or 'new'})")
            continue

        status, one_time = asc.get_all(f"/v1/subscriptionOfferCodes/{code_id}/oneTimeUseCodes?limit=50")
        if status != 200:
            asc.errors.append(f"could not list the one-time codes of \"{name}\": HTTP {status}: {errors_text(one_time)}")
        elif one_time:
            total = sum(int(b["attributes"].get("numberOfCodes") or 0) for b in one_time)
            asc.skipped.append(f"\"{name}\" has {total} one-time codes")
            asc.report.append(f"  one-time codes: {total} ({', '.join(b['id'] for b in one_time)})")
        elif offer.get("oneTimeCodeCount"):
            made = asc.write(f"add {offer['oneTimeCodeCount']} one-time codes to \"{name}\" (until {expires})", "POST",
                             "/v1/subscriptionOfferCodeOneTimeUseCodes",
                             {"data": {"type": "subscriptionOfferCodeOneTimeUseCodes",
                                       "attributes": {"numberOfCodes": offer["oneTimeCodeCount"], "expirationDate": expires},
                                       "relationships": {"offerCode": {"data": {"type": "subscriptionOfferCodes", "id": code_id}}}}})
            if made:
                asc.report.append(f"  one-time codes: {offer['oneTimeCodeCount']} until {expires} ({made['data']['id']})")

        status, customs = asc.get_all(f"/v1/subscriptionOfferCodes/{code_id}/customCodes?limit=50")
        if status != 200:
            asc.errors.append(f"could not list the custom codes of \"{name}\": HTTP {status}: {errors_text(customs)}")
            continue
        have = {c["attributes"].get("customCode"): c for c in customs}
        custom = offer.get("customCode")
        if not custom:
            continue
        if custom in have:
            c = have[custom]
            asc.skipped.append(f"custom code {custom} exists ({c['id']})")
            asc.report.append(f"  custom code {custom}: {c['id']}, {c['attributes'].get('numberOfCodes')} redemptions, "
                              f"until {c['attributes'].get('expirationDate')}")
            continue
        made = asc.write(f"add the custom code {custom} to \"{name}\" ({offer['customCodeCount']} redemptions, until {expires})",
                         "POST", "/v1/subscriptionOfferCodeCustomCodes",
                         {"data": {"type": "subscriptionOfferCodeCustomCodes",
                                   "attributes": {"customCode": custom, "numberOfCodes": offer["customCodeCount"],
                                                  "expirationDate": expires},
                                   "relationships": {"offerCode": {"data": {"type": "subscriptionOfferCodes", "id": code_id}}}}})
        if made:
            asc.report.append(f"  custom code {custom}: {made['data']['id']}, {offer['customCodeCount']} redemptions, until {expires}")
    if not codes_allowed:
        asc.owner.append("once Apple has approved the subscription (with the app version), run this again with codes "
                         "on: it adds the custom codes and the one-time codes")
        return
    asc.owner.append("download the one-time codes in App Store Connect: the app > Subscriptions > the group > the "
                     "subscription > Offer Codes > the code > One-Time Use Codes > Download (this script never reads them)")


def iap_israel_price(asc, iap_id):
    """The one-time purchase's Israeli and US prices and its base territory: (isr, usa, base) or None."""
    status, schedule = asc.get(f"/v2/inAppPurchases/{iap_id}/iapPriceSchedule?include=baseTerritory")
    if status != 200 or not schedule.get("data"):
        asc.errors.append(f"could not read the one-time purchase's price schedule: HTTP {status}: {errors_text(schedule)}")
        return None
    schedule_id = schedule["data"]["id"]
    base = (((schedule["data"].get("relationships") or {}).get("baseTerritory") or {}).get("data") or {}).get("id")
    found = {}
    for kind in ("manualPrices", "automaticPrices"):
        status, payload = asc.get(f"/v1/inAppPurchasePriceSchedules/{schedule_id}/{kind}?filter[territory]=ISR,USA"
                                  f"&include=inAppPurchasePricePoint,territory"
                                  f"&fields[inAppPurchasePricePoints]=customerPrice&limit=50")
        if status != 200:
            asc.errors.append(f"could not read the one-time purchase's {kind}: HTTP {status}: {errors_text(payload)}")
            return None
        points = {i["id"]: i for i in payload.get("included") or [] if i.get("type") == "inAppPurchasePricePoints"}
        for price in payload.get("data") or []:
            if (price.get("attributes") or {}).get("endDate"):
                continue  # a price that has ended
            rel = price.get("relationships") or {}
            territory = ((rel.get("territory") or {}).get("data") or {}).get("id")
            point = points.get(((rel.get("inAppPurchasePricePoint") or {}).get("data") or {}).get("id"))
            if territory and point and territory not in found:
                found[territory] = point["attributes"].get("customerPrice")
    return found.get("ISR"), found.get("USA"), base


def check_once_price(asc, app_id, product_id):
    status, items = asc.get_all(f"/v1/apps/{app_id}/inAppPurchasesV2?filter[productId]={q(product_id)}&limit=200")
    found = [i for i in items if i["attributes"].get("productId") == product_id] if status == 200 else []
    if not found:
        asc.errors.append(f"no one-time purchase {product_id} (HTTP {status})")
        return
    iap_id = found[0]["id"]
    prices = iap_israel_price(asc, iap_id)
    if prices is None:
        return
    isr, usa, base = prices
    wanted = float(asc.once_price)
    asc.report.append(f"one-time purchase {product_id} ({iap_id}) before: Israel ₪{isr}, US ${usa}, base {base}")
    try:
        if isr is not None and abs(float(isr) - wanted) < 0.001:
            asc.skipped.append(f"the one-time purchase already costs ₪{isr} in Israel (not changed)")
            return
    except ValueError:
        pass
    status, points = asc.get_all(f"/v2/inAppPurchases/{iap_id}/pricePoints?filter[territory]=ISR"
                                 f"&fields[inAppPurchasePricePoints]=customerPrice&limit=200")
    if status != 200:
        asc.errors.append(f"could not read the one-time purchase's Israeli price points: HTTP {status}: {errors_text(points)}")
        return
    point, exact = closest_point(points, wanted)
    if point is None:
        asc.errors.append("Apple listed no Israeli price point for the one-time purchase")
        return
    if not exact:
        asc.skipped.append(f"no Israeli price point of ₪{asc.once_price}; the closest is ₪{point['attributes']['customerPrice']}")
    local = "${price-isr}"
    made = asc.write(f"set the one-time purchase {product_id} to ₪{point['attributes']['customerPrice']} in Israel "
                     f"(Israel as the base; Apple sets the other countries)", "POST", "/v1/inAppPurchasePriceSchedules",
                     {"data": {"type": "inAppPurchasePriceSchedules",
                               "relationships": {"inAppPurchase": {"data": {"type": "inAppPurchases", "id": iap_id}},
                                                 "baseTerritory": {"data": {"type": "territories", "id": "ISR"}},
                                                 "manualPrices": {"data": [{"type": "inAppPurchasePrices", "id": local}]}}},
                      "included": [{"type": "inAppPurchasePrices", "id": local, "attributes": {"startDate": None},
                                    "relationships": {"inAppPurchaseV2": {"data": {"type": "inAppPurchases", "id": iap_id}},
                                                      "inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints",
                                                                                           "id": point["id"]}}}}]})
    if made:
        after = iap_israel_price(asc, iap_id)
        if after:
            asc.report.append(f"one-time purchase {product_id} after: Israel ₪{after[0]}, US ${after[1]}, base {after[2]}")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--app", required=True, help="Xcode scheme with a file in appstore/subscriptions, e.g. MinikPlus")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--check-only", action="store_true")
    parser.add_argument("--price", help="the owner's monthly price in the file's priceBaseTerritory (Israel unless it "
                                        "names another), e.g. 29.90; set only when none is set")
    parser.add_argument("--codes", action="store_true", help="also create the file's offer codes")
    parser.add_argument("--once-price", help="the one-time purchase's Israeli price to check, e.g. 199.00")
    args = parser.parse_args(argv)
    for name in ("price", "once_price"):
        value = getattr(args, name)
        if value is not None:
            value = value.strip().lstrip("₪") or None
            setattr(args, name, value)
        if value is not None and not re.fullmatch(r"\d{1,4}(\.\d{1,2})?", value):
            print(f"--{name.replace('_', '-')} {value}: write it like 29.90")
            return 1
    config = load_config(args.app)
    problems = check_config(config)
    for key, setting in (("productId", "MINIK_MONTHLY_PRODUCT_IDENTIFIER"),
                         ("oneTimeProductId", "MINIK_FULL_ACCESS_PRODUCT_IDENTIFIER")):
        in_project = project_setting(args.app, setting)
        if in_project and in_project != config.get(key):
            problems.append(f"{key} {config.get(key)} differs from project.yml's {setting} ({in_project})")
    if problems:
        print("The settings file has problems:\n  - " + "\n  - ".join(problems))
        return 1
    print(f"{SUBSCRIPTION_ROOT.name}/{args.app}.json is fine: {config['productId']} ({config['period']}), "
          f"{len(config['localizations'])} languages, {len(config.get('offerCodes') or [])} offer codes, matches project.yml")
    if args.check_only:
        return 0
    screenshot = SUBSCRIPTION_ROOT / f"{args.app}-review.png"
    asc = Asc(args.dry_run, price=args.price, codes=args.codes, once_price=args.once_price)
    if args.dry_run:
        print("DRY RUN: App Store Connect is only read; every change below is printed, not made.")
    try:
        fill(asc, config, screenshot if screenshot.exists() else None)
    except Refused as error:
        asc.errors.append(f"refused: {error}")
    for title, items in (("Set", asc.done), ("Skipped", asc.skipped), ("App Store Connect objects", asc.report),
                         ("For the owner in App Store Connect", asc.owner), ("ERRORS", asc.errors)):
        if items:
            print(f"\n{title}:")
            for item in items:
                print(f"  - {item}")
    print("\nNothing was submitted for review and nothing was released." + (" (dry run: nothing was changed)" if args.dry_run else ""))
    return 1 if asc.errors else 0


if __name__ == "__main__":
    sys.exit(main())
