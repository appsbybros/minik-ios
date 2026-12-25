#!/usr/bin/env python3
"""Downloads the screenshots an app's App Store version has in App Store Connect now, to look at them.

Only reads: GET requests to the App Store Connect API, then the image files from Apple's image server. The files go
to <out>/<Scheme>/<locale>/<display type>/NN-<file name>.png with an index.txt per app (version, state, sizes).
The version is the one that can still change (a draft or a rejected one), else the newest.

    ASC_KEY_ID=... ASC_ISSUER_ID=... ASC_PRIVATE_KEY=... \
    python3 Scripts/appstore-screenshots-download.py --apps MinikMultiPingPong --out build/current-screenshots
"""

import argparse
import importlib.util
import re
import sys
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
_spec = importlib.util.spec_from_file_location("appstore_metadata", ROOT / "Scripts" / "appstore-metadata.py")
meta = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(meta)

EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY",
            "READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW"}
IMAGE_HOST = re.compile(r"^https://[a-z0-9-]+\.mzstatic\.com/")


def get(path):
    """One GET (path after /v1); raises on anything but 200."""
    status, payload = meta.http_call("GET", path)
    if status != 200:
        raise SystemExit(f"GET {path}: HTTP {status}: {meta.errors_text(payload)}")
    return payload


def get_all(path):
    items = []
    while path:
        payload = get(path)
        items += payload.get("data", [])
        link = (payload.get("links") or {}).get("next")
        path = link[len(meta.API):] if link and link.startswith(meta.API + "/") else None
    return items


def safe(name):
    return re.sub(r"[^A-Za-z0-9._-]+", "-", name).strip("-") or "image"


def download(scheme, bundle, out):
    apps = get_all("/apps?" + urllib.parse.urlencode({"filter[bundleId]": bundle}))
    if not apps:
        print(f"{scheme}: no app with bundle ID {bundle}")
        return 1
    app = apps[0]
    versions = get_all(f"/apps/{app['id']}/appStoreVersions?" + urllib.parse.urlencode(
        {"filter[platform]": "IOS", "limit": "20"}))
    if not versions:
        print(f"{scheme}: no App Store version")
        return 1
    versions.sort(key=lambda v: v["attributes"].get("createdDate") or "", reverse=True)
    version = next((v for v in versions if v["attributes"].get("appStoreState") in EDITABLE), versions[0])
    attributes = version["attributes"]
    lines = [f"{scheme}: app {app['id']}, version {attributes.get('versionString')} ({attributes.get('appStoreState')})"]
    print(lines[0])
    count = 0
    for localization in get_all(f"/appStoreVersions/{version['id']}/appStoreVersionLocalizations"):
        locale = localization["attributes"]["locale"]
        for shot_set in get_all(f"/appStoreVersionLocalizations/{localization['id']}/appScreenshotSets"):
            kind = shot_set["attributes"]["screenshotDisplayType"]
            shots = get_all(f"/appScreenshotSets/{shot_set['id']}/appScreenshots")
            lines.append(f"  {locale} {kind}: {len(shots)} screenshots")
            for number, shot in enumerate(shots, 1):
                shot_attributes = shot["attributes"]
                asset = shot_attributes.get("imageAsset") or {}
                template = asset.get("templateUrl") or ""
                name = f"{number:02d}-{safe(Path(shot_attributes.get('fileName') or 'image.png').stem)}.png"
                state = (shot_attributes.get("assetDeliveryState") or {}).get("state")
                if not IMAGE_HOST.match(template):
                    lines.append(f"    {name}: no image yet ({state})")
                    continue
                url = (template.replace("{w}", str(asset.get("width"))).replace("{h}", str(asset.get("height")))
                       .replace("{f}", "png"))
                target = out / scheme / locale / kind / name
                target.parent.mkdir(parents=True, exist_ok=True)
                with urllib.request.urlopen(url, timeout=60) as response:
                    target.write_bytes(response.read())
                count += 1
                lines.append(f"    {name}: {asset.get('width')}x{asset.get('height')} ({state})")
    (out / scheme).mkdir(parents=True, exist_ok=True)
    (out / scheme / "index.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines[1:]))
    print(f"{scheme}: {count} images saved")
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--apps", required=True, help="schemes separated by commas")
    parser.add_argument("--out", required=True, help="folder for the images")
    args = parser.parse_args(argv)
    bundles = meta.scheme_bundles()
    out = Path(args.out)
    failed = 0
    for scheme in [name for name in re.split(r"[\s,]+", args.apps) if name]:
        if scheme not in bundles:
            print(f"{scheme}: not a scheme in SCHEME_BUNDLES")
            failed += 1
            continue
        failed += download(scheme, bundles[scheme], out)
    print("Only read: nothing in App Store Connect was changed.")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
