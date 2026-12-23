#!/usr/bin/env python3
"""Minik Plus English bundles no Hebrew (the owner, 2026-12-23; Android src/english-only). Run by the target's last
build phase on the built app's resources folder: every Cinema film's film.json loses its Hebrew texts (the "he" keys,
also those in "voice" and "ssml"), and the build fails if a Hebrew letter is left in a film or the bridge's success
video still has its Hebrew voice (a sound track).

    english_only_bundle.py <app resources folder>
"""
import json
import pathlib
import sys


def without_hebrew(value):
    if isinstance(value, dict):
        return {k: without_hebrew(v) for k, v in value.items() if k != "he"}
    if isinstance(value, list):
        return [without_hebrew(v) for v in value]
    return value


def hebrew(text):
    return any("֐" <= c <= "׿" for c in text)


def main():
    resources = pathlib.Path(sys.argv[1])
    films = sorted((resources / "Cinema" / "films").glob("*/film.json"))
    if not films:
        sys.exit(f"error: no films in {resources / 'Cinema' / 'films'}")
    for film in films:
        data = json.loads(film.read_text(encoding="utf-8"))
        text = json.dumps(without_hebrew(data), ensure_ascii=False, indent=1) + "\n"
        if hebrew(text):
            sys.exit(f"error: Hebrew left in {film}")
        film.write_text(text, encoding="utf-8")
    video = resources / "letter_bridge_success.mp4"
    if not video.is_file():
        sys.exit(f"error: {video} is missing")
    # The silent copy has no sound track: an MP4's audio track has a "soun" handler.
    if b"soun" in video.read_bytes():
        sys.exit(f"error: {video} still has a sound track (the Hebrew voice)")
    print(f"English only: {len(films)} films without Hebrew, the bridge video without a voice")


if __name__ == "__main__":
    main()
