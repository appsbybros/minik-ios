"""Fills in the App Store Connect forms a version needs before App Review, other than its texts, screenshots and
build (Scripts/appstore-metadata.py) and its in-app purchases (Scripts/appstore-iap.py):

    python3 Scripts/appstore-review-setup.py --apps MinikPingPong,MinikMultiPingPong --dry-run
    python3 Scripts/appstore-review-setup.py --apps MinikPingPong,MinikMultiPingPong
    python3 Scripts/appstore-review-setup.py --apps MinikMaze --open-version --dry-run
    python3 Scripts/appstore-review-setup.py --check-only --apps all        (offline: checks the files, needs no key)

For each app (Xcode scheme) it sets, from appstore/review/<Scheme>.json:
- the content rights answer (the app's contentRightsDeclaration);
- the categories of the editable app information (primary, its two subcategories, secondary);
- the age rating questionnaire (the editable app information's ageRatingDeclaration). Every question Apple asks must
  be answered in the file; with "ageRatingOnlyUnanswered" only the questions still unanswered are sent;
- the app's price, only ever "free" (the US free price point as the base price), and only when no price is set (a
  set price is reported, never changed); and, when the app has no availability yet, the reference app's territories;
- the version's App Review information: the contact person copied at run time from another app's App Review
  information ("reviewContactFrom"; the contact is never printed or stored), "sign-in required" off, and the notes in
  appstore/review/<Scheme>-notes.txt.

With --open-version it first brings an open version to the project's version (Minik Maze 1.5.1 -> 1.5.3): the
version that is still editable (also a draft inside an open review submission, READY_FOR_REVIEW) is renamed, and the
newest processed build of the project's version is attached.

It is idempotent: what already matches is reported and left alone. --dry-run reads App Store Connect and prints every
change without making one. It never submits, withdraws or releases anything: the guard refuses every write outside the
short list below, and every review submission, release and in-app purchase endpoint for writing.
Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_PRIVATE_KEY (the .p8 text) and PyJWT with cryptography. Prints no secrets.
"""
import argparse
import importlib.util
import json
import re
import sys
import urllib.parse
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REVIEW_ROOT = ROOT / "appstore" / "review"
HOST = "https://api.appstoreconnect.apple.com"
_spec = importlib.util.spec_from_file_location("appstore_metadata", ROOT / "Scripts" / "appstore-metadata.py")
meta = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(meta)

CONTENT_RIGHTS = {"DOES_NOT_USE_THIRD_PARTY_CONTENT", "USES_THIRD_PARTY_CONTENT"}
CONTACT_FIELDS = ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")
REVIEW_ATTRIBUTES = set(CONTACT_FIELDS) | {"demoAccountRequired", "notes"}
NOTES_LIMIT = 4000
# Age-rating answers that may stay empty: overrides, the Kids age band (only for "Made for Kids") and the info link.
OPTIONAL_AGE_RATING = {"ageRatingOverride", "ageRatingOverrideV2", "koreaAgeRatingOverride", "kidsAgeBand",
                       "developerAgeRatingInfoUrl", "gracRatingClassificationNumber"}
AGE_RATING_LEVELS = {"NONE", "INFREQUENT_OR_MILD", "FREQUENT_OR_INTENSE", "INFREQUENT", "FREQUENT"}
# A version that can still change (READY_FOR_REVIEW: a draft inside a review submission that was not sent).
EDITABLE_VERSION = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY",
                    "READY_FOR_REVIEW"}
LIVE_INFO_STATES = {"READY_FOR_DISTRIBUTION", "READY_FOR_SALE", "REPLACED_WITH_NEW_INFO"}
CATEGORY_SLOTS = (("primary", "primaryCategory"), ("primarySubcategoryOne", "primarySubcategoryOne"),
                  ("primarySubcategoryTwo", "primarySubcategoryTwo"), ("secondary", "secondaryCategory"))


# ---- The settings files -------------------------------------------------------------------------------------------

def load_config(scheme, root=REVIEW_ROOT):
    path = Path(root) / f"{scheme}.json"
    if not path.is_file():
        return None, f"{path.name} does not exist"
    try:
        return json.loads(path.read_text(encoding="utf-8")), None
    except json.JSONDecodeError as error:
        return None, f"{path.name}: {error}"


def load_notes(scheme, root=REVIEW_ROOT):
    path = Path(root) / f"{scheme}-notes.txt"
    if not path.is_file():
        return None
    return meta.read_text(path)


def check_config(scheme, config, notes, bundles):
    """Problems in an app's settings, as sentences (empty when fine)."""
    problems = []
    # contentRights and categories may be left out: then App Store Connect's answer is kept.
    if "contentRights" in config and config["contentRights"] not in CONTENT_RIGHTS:
        problems.append(f"contentRights must be one of {', '.join(sorted(CONTENT_RIGHTS))}")
    categories = config.get("categories") or {}
    if "categories" in config and not categories.get("primary"):
        problems.append("categories.primary is missing")
    for key, value in categories.items():
        if key not in dict(CATEGORY_SLOTS):
            problems.append(f"categories.{key}: not one of {', '.join(k for k, _ in CATEGORY_SLOTS)}")
        elif value is not None and not re.fullmatch(r"[A-Z_]+", str(value)):
            problems.append(f"categories.{key}: {value!r} is not an App Store category ID")
    answers = config.get("ageRating")
    if not isinstance(answers, dict) or not answers:
        problems.append("ageRating answers are missing")
    else:
        for key, value in answers.items():
            if isinstance(value, bool):
                continue
            if not isinstance(value, str) or value not in AGE_RATING_LEVELS:
                problems.append(f"ageRating.{key}: {value!r} is neither true/false nor one of {', '.join(sorted(AGE_RATING_LEVELS))}")
    if config.get("price") != "free":
        problems.append('price must be "free" (this script sets no other price)')
    sources = config.get("reviewContactFrom") or []
    if not sources:
        problems.append("reviewContactFrom names no app to copy the App Review contact from")
    for source in sources:
        if source == scheme:
            problems.append("reviewContactFrom names the app itself")
        elif source not in bundles:
            problems.append(f"reviewContactFrom: {source} is not a scheme in SCHEME_BUNDLES")
    if not isinstance(config.get("demoAccountRequired"), bool):
        problems.append("demoAccountRequired must be true or false")
    if notes is None:
        problems.append(f"{scheme}-notes.txt (the App Review notes) is missing")
    else:
        if len(notes) > NOTES_LIMIT:
            problems.append(f"the notes have {len(notes)} characters, more than App Store Connect's {NOTES_LIMIT}")
        if not notes.strip():
            problems.append("the notes are empty")
        if "�" in notes:
            problems.append("the notes contain a replacement character (broken encoding)")
    return problems


# ---- The App Store Connect API, with the guard ------------------------------------------------------------------

class Refused(Exception):
    """A request this script must never send."""


# Never, not even for reading: releases. Never written: review submissions, in-app purchases, subscriptions.
NEVER = re.compile(r"releaseRequest|phasedRelease|customerReview", re.I)
NO_WRITE = re.compile(r"submi|inAppPurchase|subscription|appStoreVersionLocalization|appScreenshot", re.I)
# (method, path, attributes the body may set (None = any, checked by the caller), needs --open-version)
WRITES = [
    ("PATCH", r"/v1/apps/[\w-]+", {"contentRightsDeclaration"}, False),
    ("PATCH", r"/v1/appInfos/[\w-]+", set(), False),
    ("PATCH", r"/v1/ageRatingDeclarations/[\w-]+", None, False),
    ("POST", r"/v1/appPriceSchedules", set(), False),
    ("POST", r"/v2/appAvailabilities", {"availableInNewTerritories"}, False),
    ("POST", r"/v1/appStoreReviewDetails", REVIEW_ATTRIBUTES, False),
    ("PATCH", r"/v1/appStoreReviewDetails/[\w-]+", REVIEW_ATTRIBUTES, False),
    ("PATCH", r"/v1/appStoreVersions/[\w-]+", {"versionString"}, True),
    ("PATCH", r"/v1/appStoreVersions/[\w-]+/relationships/build", None, True),
]


def check_request(method, path, body=None, open_version=False):
    """Raises Refused unless the request is a read or one of the writes in WRITES."""
    method = method.upper()
    bare = path.split("?", 1)[0]
    if not re.match(r"^/v[12]/", bare) or "//" in bare or ".." in bare or "://" in path:
        raise Refused(f"{method} {path}: not a plain App Store Connect API path")
    if NEVER.search(path):
        raise Refused(f"{method} {path}: this script never touches releases")
    if body is not None and re.search(r'"(submitted|submit|canceled|removed|resolved|releaseType)"\s*:', json.dumps(body)):
        raise Refused(f"{method} {path}: the body asks to submit, withdraw or release")
    if method == "GET":
        return
    if NO_WRITE.search(bare):
        raise Refused(f"{method} {path}: this script never changes submissions, purchases, texts or screenshots")
    for allowed_method, pattern, attributes, needs_open in WRITES:
        if method == allowed_method and re.fullmatch(pattern, bare):
            if needs_open and not open_version:
                raise Refused(f"{method} {path}: only with --open-version")
            data = (body or {}).get("data")
            sent = set(data.get("attributes", {})) if isinstance(data, dict) else set()
            if attributes is not None and sent - attributes:
                raise Refused(f"{method} {path}: may not set {', '.join(sorted(sent - attributes))}")
            return
    raise Refused(f"{method} {path}: not one of the store-form edits this script may make")


def http_call(method, path, body=None):
    """One App Store Connect request; path starts with /v1/ or /v2/ (appstore-metadata.py's call, its retries)."""
    saved = meta.API
    meta.API = HOST + path[:3]
    try:
        return meta.http_call(method, path[3:], body)
    finally:
        meta.API = saved


errors_text = meta.errors_text


class Asc:
    """The API with the guard. In a dry run every write is printed and not sent."""

    def __init__(self, dry_run, open_version=False, transport=None):
        self.dry_run, self.open_version = dry_run, open_version
        self.transport = transport or http_call

    def get(self, path):
        check_request("GET", path)
        return self.transport("GET", path, None)

    def get_all(self, path):
        items = []
        while path:
            status, payload = self.get(path)
            if status != 200:
                return status, payload
            items += payload.get("data", [])
            link = (payload.get("links") or {}).get("next")
            if link and not link.startswith(HOST + "/"):
                raise Refused(f"next link outside the API: {link}")
            path = link[len(HOST):] if link else None
        return 200, items

    def write(self, report, what, method, path, body):
        """Makes one change, or in a dry run reports it. Returns the payload, None in a dry run, False on failure."""
        check_request(method, path, body, self.open_version)
        if self.dry_run:
            report.done.append("would " + what)
            return None
        status, payload = self.transport(method.upper(), path, body)
        if status not in (200, 201, 204):
            report.errors.append(f"{what}: HTTP {status}: {errors_text(payload)}")
            for error in (payload or {}).get("errors", [])[:5]:
                report.errors.append("  " + json.dumps({k: error.get(k) for k in ("code", "title", "detail", "source")},
                                                       ensure_ascii=False))
            return False
        report.done.append(what)
        return payload or {}


class Report:
    def __init__(self, scheme):
        self.scheme = scheme
        self.info, self.done, self.skipped, self.owner, self.errors = [], [], [], [], []

    def print(self):
        print(f"\n===== {self.scheme} =====")
        for title, items in (("Read", self.info), ("Set", self.done), ("Already done / left alone", self.skipped),
                             ("For the owner", self.owner), ("ERRORS", self.errors)):
            if items:
                print(f"{title}:")
                for item in items:
                    print(f"  - {item}")


def q(value):
    return urllib.parse.quote(str(value), safe="")


def state_of(item):
    attributes = item.get("attributes", {})
    return attributes.get("appStoreState") or attributes.get("appVersionState") or attributes.get("state") or "?"


def info_state(item):
    attributes = item.get("attributes", {})
    return attributes.get("state") or attributes.get("appStoreState") or "?"


# ---- One app -----------------------------------------------------------------------------------------------------

class AppSetup:
    def __init__(self, asc, scheme, bundles, version, config, notes, open_version=False):
        self.asc, self.scheme, self.bundles, self.version = asc, scheme, bundles, version
        self.config, self.notes, self.open_version = config, notes, open_version
        self.report = Report(scheme)
        self._apps = {}

    def run(self):
        try:
            self._run()
        except Refused as error:
            self.report.errors.append(f"refused: {error}")
        return self.report

    def find_app(self, scheme):
        if scheme in self._apps:
            return self._apps[scheme]
        bundle = self.bundles[scheme]
        status, apps = self.asc.get_all(f"/v1/apps?filter[bundleId]={q(bundle)}")
        found = next((a for a in apps if a.get("attributes", {}).get("bundleId") == bundle), None) if status == 200 else None
        self._apps[scheme] = found
        return found

    def _run(self):
        report = self.report
        app = self.find_app(self.scheme)
        if not app:
            report.errors.append(f"no App Store Connect app with bundle ID {self.bundles[self.scheme]}")
            return
        self.app_id = app["id"]
        report.info.append(f"app {self.app_id} ({self.bundles[self.scheme]}), project version {self.version}")
        version = self._version()
        if "contentRights" in self.config:
            self._content_rights(app)
        else:
            report.skipped.append(f"content rights kept ({app['attributes'].get('contentRightsDeclaration') or 'not answered'})")
        info = self._app_info()
        if info:
            if "categories" in self.config:
                self._categories(info)
            else:
                current = self._current_categories(info["id"]) or {}
                report.skipped.append("categories kept (" + ", ".join(f"{k} {v}" for k, v in current.items() if v) + ")")
            self._age_rating(info)
        self._price()
        self._availability()
        if version:
            self._review_detail(version)
        self._submissions()

    # The version (and, with --open-version, its name and build)

    def _version(self):
        report = self.report
        status, versions = self.asc.get_all(f"/v1/apps/{self.app_id}/appStoreVersions?filter[platform]=IOS&limit=50")
        if status != 200:
            report.errors.append(f"could not read the versions: HTTP {status}: {errors_text(versions)}")
            return None
        for v in versions:
            report.info.append(f"version {v['attributes'].get('versionString')}: {state_of(v)} ({v['id']})")
        target = next((v for v in versions if v["attributes"].get("versionString") == self.version), None)
        if target is None and self.open_version:
            target = next((v for v in versions if state_of(v) in EDITABLE_VERSION), None)
            if target is None:
                report.errors.append(f"no editable version to rename to {self.version}")
                return None
            old = target["attributes"].get("versionString")
            result = self.asc.write(report, f"rename version {old} ({state_of(target)}) to {self.version}", "PATCH",
                                    f"/v1/appStoreVersions/{target['id']}",
                                    {"data": {"type": "appStoreVersions", "id": target["id"],
                                              "attributes": {"versionString": self.version}}})
            if result is False:
                report.owner.append(f"App Store Connect refused renaming {old} while it is {state_of(target)}: take the "
                                    "version out of its review submission first (App Store Connect: the version page > "
                                    "Remove from review), then run this again")
                return None
        if target is None:
            report.errors.append(f"no App Store version {self.version} (the App Store metadata workflow creates it; "
                                 "a version inside a review submission needs --open-version)")
            return None
        state = state_of(target)
        if state not in EDITABLE_VERSION:
            report.skipped.append(f"version {target['attributes'].get('versionString')} is {state}: its App Review "
                                  "information is not changed")
            return None
        if self.open_version:
            self._build(target)
        return target

    def _build(self, version):
        report = self.report
        query = urllib.parse.urlencode({"filter[app]": self.app_id, "filter[preReleaseVersion.version]": self.version,
                                        "filter[processingState]": "VALID", "filter[expired]": "false",
                                        "sort": "-uploadedDate", "limit": 1})
        status, payload = self.asc.get(f"/v1/builds?{query}")
        builds = payload.get("data", []) if status == 200 else []
        if not builds:
            report.errors.append(f"no processed (VALID) build of {self.version} to attach")
            return
        build = builds[0]
        number = build["attributes"].get("version")
        status, current = self.asc.get(f"/v1/appStoreVersions/{version['id']}/build")
        current = (current or {}).get("data") if status == 200 else None
        if current and current.get("id") == build["id"]:
            report.skipped.append(f"build {self.version} ({number}) is already attached")
            return
        before = current["attributes"].get("version") if current else "none"
        self.asc.write(report, f"attach build {self.version} ({number}) instead of {before}", "PATCH",
                       f"/v1/appStoreVersions/{version['id']}/relationships/build",
                       {"data": {"type": "builds", "id": build["id"]}})

    # Content rights

    def _content_rights(self, app):
        wanted = self.config["contentRights"]
        current = app["attributes"].get("contentRightsDeclaration")
        if current == wanted:
            self.report.skipped.append(f"content rights already {wanted}")
            return
        self.asc.write(self.report, f"content rights: {current or 'not answered'} -> {wanted}", "PATCH",
                       f"/v1/apps/{self.app_id}",
                       {"data": {"type": "apps", "id": self.app_id, "attributes": {"contentRightsDeclaration": wanted}}})

    # App information: categories and age rating

    def _app_info(self, app_id=None):
        status, infos = self.asc.get_all(f"/v1/apps/{app_id or self.app_id}/appInfos?limit=10")
        if status != 200 or not infos:
            if app_id is None:
                self.report.errors.append(f"could not read the app information: HTTP {status}")
            return None
        editable = [i for i in infos if info_state(i) not in LIVE_INFO_STATES]
        if app_id is not None:
            return editable[0] if editable else infos[0]
        for i in infos:
            self.report.info.append(f"app information {i['id']}: {info_state(i)}, age rating "
                                    f"{i['attributes'].get('appStoreAgeRating') or '-'}")
        if not editable:
            self.report.skipped.append("no editable app information (every one is live): categories and age rating "
                                       "left alone")
            return None
        return editable[0]

    def _current_categories(self, info_id):
        include = ",".join(name for _, name in CATEGORY_SLOTS)
        status, payload = self.asc.get(f"/v1/appInfos/{info_id}?include={include}")
        if status != 200:
            return None
        relationships = payload.get("data", {}).get("relationships", {})
        return {key: ((relationships.get(name) or {}).get("data") or {}).get("id") for key, name in CATEGORY_SLOTS}

    def _categories(self, info):
        report = self.report
        current = self._current_categories(info["id"])
        if current is None:
            report.errors.append("could not read the categories")
            return
        reference = self.reference_categories()
        if reference:
            report.info.append("reference categories (" + self.reference_scheme() + "): "
                               + ", ".join(f"{k} {v}" for k, v in reference.items() if v))
        wanted = {key: value for key, value in self.config["categories"].items() if value}
        for key, value in wanted.items():
            status, category = self.asc.get(f"/v1/appCategories/{q(value)}?include=parent")
            if status != 200:
                report.errors.append(f"category {value} does not exist in App Store Connect (HTTP {status})")
                return
            parent = ((category.get("data", {}).get("relationships", {}).get("parent") or {}).get("data") or {}).get("id")
            if key.startswith("primarySub") and parent != wanted.get("primary"):
                report.errors.append(f"{value} is not a subcategory of {wanted.get('primary')} (its parent: {parent})")
                return
        change = {key: value for key, value in wanted.items() if current.get(key) != value}
        if not change:
            report.skipped.append("categories already " + ", ".join(f"{k} {v}" for k, v in wanted.items()))
            return
        relationships = {name: {"data": {"type": "appCategories", "id": change[key]}}
                         for key, name in CATEGORY_SLOTS if key in change}
        self.asc.write(report, "categories: " + ", ".join(f"{k} {current.get(k) or '-'} -> {v}" for k, v in change.items()),
                       "PATCH", f"/v1/appInfos/{info['id']}",
                       {"data": {"type": "appInfos", "id": info["id"], "relationships": relationships}})

    def reference_scheme(self):
        return self.config.get("ageRatingReference") or (self.config.get("reviewContactFrom") or [None])[0]

    def reference_categories(self):
        scheme = self.reference_scheme()
        app = self.find_app(scheme) if scheme else None
        info = self._app_info(app["id"]) if app else None
        return self._current_categories(info["id"]) if info else None

    def reference_age_rating(self):
        scheme = self.reference_scheme()
        app = self.find_app(scheme) if scheme else None
        info = self._app_info(app["id"]) if app else None
        if not info:
            return {}
        status, payload = self.asc.get(f"/v1/appInfos/{info['id']}/ageRatingDeclaration")
        return ((payload.get("data") or {}).get("attributes") or {}) if status == 200 else {}

    def _age_rating(self, info):
        report = self.report
        status, payload = self.asc.get(f"/v1/appInfos/{info['id']}/ageRatingDeclaration")
        data = payload.get("data") if status == 200 else None
        if not data:
            report.errors.append(f"could not read the age rating questionnaire: HTTP {status}")
            return
        current = data.get("attributes") or {}
        reference = self.reference_age_rating()
        if reference:
            report.info.append(f"reference age rating ({self.reference_scheme()}): "
                               + ", ".join(f"{k}={json.dumps(v)}" for k, v in sorted(reference.items())))
        report.info.append("current age rating: " + ", ".join(f"{k}={json.dumps(v)}" for k, v in sorted(current.items())))
        answers = dict(self.config["ageRating"])
        only_open = bool(self.config.get("ageRatingOnlyUnanswered"))
        unknown = sorted(set(answers) - set(current))
        if unknown:
            report.errors.append(f"not questions App Store Connect asks: {', '.join(unknown)}; nothing was sent")
            return
        missing = sorted(k for k, v in current.items() if v is None and k not in OPTIONAL_AGE_RATING and k not in answers)
        if not only_open:
            missing += sorted(k for k in current if k not in OPTIONAL_AGE_RATING and k not in answers and k not in missing)
        if missing:
            report.errors.append(f"questions not answered in {self.scheme}.json: {', '.join(missing)}; nothing was sent")
            return
        if only_open:
            kept = {k: v for k, v in answers.items() if current.get(k) is not None and current.get(k) != v}
            for key, value in kept.items():
                report.skipped.append(f"age rating {key} is already {json.dumps(current[key])} (kept; the file says "
                                      f"{json.dumps(value)})")
            answers = {k: v for k, v in answers.items() if current.get(k) is None}
        problems = []
        for key, value in answers.items():
            known = current.get(key) if current.get(key) is not None else reference.get(key)
            if known is not None and isinstance(known, bool) != isinstance(value, bool):
                problems.append(f"{key}: App Store Connect uses {type(known).__name__} values ({json.dumps(known)}), "
                                f"the file has {json.dumps(value)}")
        if problems:
            report.errors += ["age rating type mismatch: " + p for p in problems] + ["nothing was sent"]
            return
        change = {k: v for k, v in answers.items() if current.get(k) != v}
        if not change:
            report.skipped.append("every age rating question already has the file's answer")
            return
        self.asc.write(report, "age rating: " + ", ".join(f"{k} {json.dumps(current.get(k))} -> {json.dumps(v)}"
                                                          for k, v in sorted(change.items())),
                       "PATCH", f"/v1/ageRatingDeclarations/{data['id']}",
                       {"data": {"type": "ageRatingDeclarations", "id": data["id"], "attributes": change}})

    # Price (free) and availability

    def _price(self):
        report = self.report
        status, schedule = self.asc.get(f"/v1/apps/{self.app_id}/appPriceSchedule")
        schedule_id = (schedule.get("data") or {}).get("id") if status == 200 else None
        points = []
        if schedule_id:
            status, prices = self.asc.get(f"/v1/appPriceSchedules/{schedule_id}/manualPrices"
                                          "?include=appPricePoint&limit=50")
            if status == 200:
                points = [p for p in prices.get("included", []) if p.get("type") == "appPricePoints"]
        if points:
            amounts = sorted({p["attributes"].get("customerPrice") for p in points})
            if all(_is_zero(a) for a in amounts):
                report.skipped.append("price already free")
            else:
                report.owner.append(f"a price is set ({', '.join(str(a) for a in amounts)}); not changed: this script "
                                    "only sets free")
            return
        status, free = self.asc.get_all(f"/v1/apps/{self.app_id}/appPricePoints?filter[territory]=USA"
                                        "&fields[appPricePoints]=customerPrice&limit=200")
        free = [p for p in free if _is_zero(p.get("attributes", {}).get("customerPrice"))] if status == 200 else []
        if len(free) != 1:
            report.errors.append(f"could not find the single US free price point (HTTP {status}, {len(free)} found)")
            return
        local = "${price-free}"
        self.asc.write(report, "price: free (US free price point as the base price; every country free)", "POST",
                       "/v1/appPriceSchedules",
                       {"data": {"type": "appPriceSchedules",
                                 "relationships": {"app": {"data": {"type": "apps", "id": self.app_id}},
                                                   "baseTerritory": {"data": {"type": "territories", "id": "USA"}},
                                                   "manualPrices": {"data": [{"type": "appPrices", "id": local}]}}},
                        "included": [{"type": "appPrices", "id": local, "attributes": {"startDate": None},
                                      "relationships": {"appPricePoint": {"data": {"type": "appPricePoints",
                                                                                   "id": free[0]["id"]}}}}]})

    def _territories(self, app_id):
        """(availableInNewTerritories, [territory IDs available], [territory IDs not available]) of an app, or None
        when it has no availability."""
        status, availability = self.asc.get(f"/v1/apps/{app_id}/appAvailabilityV2")
        data = availability.get("data") if status == 200 else None
        if not data:
            return None
        status, rows = self.asc.get_all(f"/v2/appAvailabilities/{data['id']}/territoryAvailabilities"
                                        "?include=territory&limit=200")
        if status != 200:
            return data.get("attributes", {}).get("availableInNewTerritories"), None, None
        listed = [(((r.get("relationships", {}).get("territory") or {}).get("data") or {}).get("id"),
                   bool(r.get("attributes", {}).get("available"))) for r in rows]
        return (data.get("attributes", {}).get("availableInNewTerritories"),
                sorted(t for t, available in listed if t and available), sorted(t for t, available in listed if t and not available))

    def _availability(self):
        report = self.report
        own = self._territories(self.app_id)
        if own is not None:
            count = "?" if own[1] is None else len(own[1])
            report.skipped.append(f"availability already set: {count} territories, new territories {own[0]}")
            return
        scheme = self.reference_scheme()
        app = self.find_app(scheme) if scheme else None
        reference = self._territories(app["id"]) if app else None
        if not reference or not reference[1]:
            report.owner.append("the app has no availability yet and the reference app's could not be read: choose "
                                "the countries in App Store Connect (Pricing and Availability)")
            return
        # Apple wants every territory in the request: the reference's own, the ones it is not in as not available.
        new_territories, territories, closed = reference
        listed = [(t, True) for t in territories] + [(t, False) for t in closed or []]
        ids = {t: "${t-" + t + "}" for t, _ in listed}
        self.asc.write(report, f"availability: the {len(territories)} territories of {scheme}"
                               + (f" (not {', '.join(closed)})" if closed else "")
                               + f", new territories {bool(new_territories)}", "POST", "/v2/appAvailabilities",
                       {"data": {"type": "appAvailabilities",
                                 "attributes": {"availableInNewTerritories": bool(new_territories)},
                                 "relationships": {"app": {"data": {"type": "apps", "id": self.app_id}},
                                                   "territoryAvailabilities": {"data": [
                                                       {"type": "territoryAvailabilities", "id": ids[t]}
                                                       for t, _ in listed]}}},
                        "included": [{"type": "territoryAvailabilities", "id": ids[t], "attributes": {"available": available},
                                      "relationships": {"territory": {"data": {"type": "territories", "id": t}}}}
                                     for t, available in listed]})

    # App Review information

    def _contact_from_sources(self):
        """(scheme, {the four contact fields}) from the first source app with a complete contact, or (None, None)."""
        for scheme in self.config["reviewContactFrom"]:
            app = self.find_app(scheme)
            if not app:
                continue
            status, versions = self.asc.get_all(f"/v1/apps/{app['id']}/appStoreVersions?filter[platform]=IOS&limit=10")
            if status != 200:
                continue
            versions.sort(key=lambda v: v.get("attributes", {}).get("createdDate") or "", reverse=True)
            for version in versions[:5]:
                status, payload = self.asc.get(f"/v1/appStoreVersions/{version['id']}/appStoreReviewDetail")
                attributes = ((payload.get("data") or {}).get("attributes") or {}) if status == 200 else {}
                if all((attributes.get(k) or "").strip() for k in CONTACT_FIELDS):
                    return scheme, {k: attributes[k] for k in CONTACT_FIELDS}
        return None, None

    def _review_detail(self, version):
        report = self.report
        status, payload = self.asc.get(f"/v1/appStoreVersions/{version['id']}/appStoreReviewDetail")
        detail = payload.get("data") if status == 200 else None
        current = (detail or {}).get("attributes") or {}
        change, said = {}, []
        if not all((current.get(k) or "").strip() for k in CONTACT_FIELDS):
            source, contact = self._contact_from_sources()
            if not contact:
                report.owner.append("no app named in reviewContactFrom has a complete App Review contact: fill in the "
                                    "contact on the version page (App Review Information)")
            else:
                change.update(contact)
                said.append(f"contact copied from {source}'s App Review information (not shown)")
        else:
            report.skipped.append("App Review contact already complete (kept, not shown)")
        if current.get("demoAccountRequired") is not self.config["demoAccountRequired"]:
            change["demoAccountRequired"] = self.config["demoAccountRequired"]
            said.append(f"sign-in required {current.get('demoAccountRequired')} -> {self.config['demoAccountRequired']}")
        if (current.get("notes") or "").replace("\r\n", "\n").strip() != self.notes:
            change["notes"] = self.notes
            said.append(f"notes {len(current.get('notes') or '')} -> {len(self.notes)} characters")
        else:
            report.skipped.append(f"App Review notes already up to date ({len(self.notes)} characters)")
        if not change:
            return
        what = "App Review information: " + "; ".join(said)
        if detail:
            self.asc.write(report, what, "PATCH", f"/v1/appStoreReviewDetails/{detail['id']}",
                           {"data": {"type": "appStoreReviewDetails", "id": detail["id"], "attributes": change}})
        else:
            self.asc.write(report, what, "POST", "/v1/appStoreReviewDetails",
                           {"data": {"type": "appStoreReviewDetails", "attributes": change,
                                     "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions",
                                                                                    "id": version["id"]}}}}})

    # Review submissions (read only)

    def _submissions(self):
        status, submissions = self.asc.get_all(f"/v1/reviewSubmissions?filter[app]={self.app_id}"
                                               "&filter[platform]=IOS&limit=20")
        if status != 200:
            return
        for s in submissions:
            state = s.get("attributes", {}).get("state")
            line = f"review submission {s['id']}: {state}"
            if state in ("READY_FOR_REVIEW", "UNRESOLVED_ISSUES", "WAITING_FOR_REVIEW", "IN_REVIEW"):
                status, items = self.asc.get(f"/v1/reviewSubmissions/{s['id']}/items"
                                             "?include=appStoreVersion,inAppPurchaseVersion&limit=50")
                for item in (items.get("data", []) if status == 200 else []):
                    held = [f"{name} {(rel.get('data') or {}).get('id')}"
                            for name, rel in (item.get("relationships") or {}).items() if rel.get("data")]
                    line += f"; item {item['id']} {item.get('attributes', {}).get('state')} ({', '.join(held) or '?'})"
            self.report.info.append(line)


def _is_zero(value):
    try:
        return float(value) == 0
    except (TypeError, ValueError):
        return False


# ---- Command line ---------------------------------------------------------------------------------------------------

def main(argv=None, transport=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--apps", required=True, help='schemes separated by commas, or "all" (every appstore/review file)')
    parser.add_argument("--dry-run", action="store_true", help="print the changes without making them")
    parser.add_argument("--check-only", action="store_true", help="only check the settings files offline")
    parser.add_argument("--open-version", action="store_true",
                        help="rename the open version to the project's version and attach its newest build")
    parser.add_argument("--review-root", default=str(REVIEW_ROOT), help=argparse.SUPPRESS)
    args = parser.parse_args(argv)

    bundles = meta.scheme_bundles()
    root = Path(args.review_root)
    with_files = sorted(p.stem for p in root.glob("*.json")) if root.is_dir() else []
    names = with_files if args.apps.strip() == "all" else [n for n in re.split(r"[\s,]+", args.apps) if n]
    versions = meta.app_versions()
    failed = False
    plans = []
    for scheme in names:
        if scheme not in bundles:
            print(f"{scheme}: not a scheme in SCHEME_BUNDLES")
            failed = True
            continue
        config, problem = load_config(scheme, root)
        notes = load_notes(scheme, root)
        problems = [problem] if problem else check_config(scheme, config, notes, bundles)
        if not versions.get(scheme):
            problems.append("no marketing version in project.yml")
        if problems:
            print(f"{scheme}: the settings have problems:\n  - " + "\n  - ".join(problems))
            failed = True
            continue
        print(f"{scheme}: settings fine (version {versions[scheme]}, notes {len(notes)} characters, "
              f"{len(config['ageRating'])} age rating answers)")
        plans.append((scheme, config, notes))
    if args.check_only or failed:
        return 1 if failed else 0

    import os
    if transport is None:
        for name in ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_PRIVATE_KEY"):
            if not os.environ.get(name, "").strip():
                print(f"Missing required secret: {name}")
                return 1
    print("DRY RUN: App Store Connect is only read; every change below is printed, not made." if args.dry_run
          else "Changing App Store Connect. Nothing is submitted for review.")
    asc = Asc(args.dry_run, args.open_version, transport)
    reports = [AppSetup(asc, scheme, bundles, versions[scheme], config, notes, args.open_version).run()
               for scheme, config, notes in plans]
    for report in reports:
        report.print()
    bad = [r.scheme for r in reports if r.errors]
    print("\nNothing was submitted, withdrawn or released." + (" (dry run: nothing was changed)" if args.dry_run else ""))
    if bad:
        print("Problems in: " + ", ".join(bad))
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
