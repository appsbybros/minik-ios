#!/usr/bin/env python3
"""Static audit of the Multi Ping Pong iOS port (target MinikMultiPingPong, sources in MultiPong/).

Checks, without building or touching the network:
  * the public entry points shared Sources/** rely on still exist (ModernPongView, ModernPongExperience, ModernPongResult);
  * the Firebase client writes only under minikCrossPong/ with the Android app name and bundle id;
  * ads stay off (no interstitial unit, no ad unit IDs) in MultiPong/;
  * the Firebase rules mirror keeps the root closed and matches the hash recorded in docs/multi-pong-ios-handoff.md;
  * every unit-test file imports the app module with @testable;
  * braces, brackets and parentheses balance in every Swift file of MultiPong/ and Tests/MultiPongTests/;
  * the text catalog (MultiPong/MPTextCatalog.swift, Android AppText) is complete: four non-blank columns per row, no
    duplicate keys, and every {n} of a translation exists in its English key;
  * MPText.resourceTexts (Android strings.xml texts that differ from the catalog row of their English text) names catalog
    keys and catalog languages, really differs from the catalog, and its texts are shown through MPText.resource, never t();
  * the six app languages agree in MPText.swift and in the CFBundleLocalizations of the MinikMultiPingPong target;
  * (5c1aa4d) the separate team-room root `minikCrossTeams` stays in the merged rules, the team protocol keeps its Android
    names, and the 5c1aa4d art and audio are in Resources/MultiPongAssets.xcassets.
  * (stage 1, 2026-11-09) Starter and the elimination final on the cross table against the Android sources at STAGE1_COMMIT
    (dd94c09, read with `git show` from --android or the MinikCrossPong checkout next to this repository): the control levels,
    their wire values, Starter's tolerances, stroke and tap depth, ControlChoice, the picker order, every Starter and final-duel
    text with Android's resource text in six languages, the catalog rows novemberSix2026 and the final-duel rules.
  * (stage 2, 2026-11-09) the court, camera and characters against the same STAGE1_COMMIT: the changed Minik art and atlas
    byte for byte, the court's tilt, margin, fit and grounded stances, the close camera, the far name badge, the table-rim body
    mask, the traced front hands of Minik, Mia, Flare and Kyra, the terrace foliage polygons, and the classic court's tabletop,
    far Minik, slim rim, landscape anchor and reception pivot.
  * (stage 3, 2026-11-09) playing against the same STAGE1_COMMIT: single-tap Starter/Standard returns and their separate aiming
    gesture (moveOnly / canAimReturn / aimReturn) on both courts, court-tap aiming (tappedAim, otherCourt), the drawn paddle's
    recovery (CrossPaddlePose), the learners' footwork reach and drag, the double tap's 40-substep hold and system timeout, the
    slower raised pass, the aiming lessons' wait, and the loose ball after a point (LooseBall, its far-end stop, the draw order,
    the checkpoint rules), rule by rule.
  * (stage 4, 2026-11-09) rooms against the same STAGE1_COMMIT: the Firebase rules mirror (merged and fragment) byte for byte
    with Android's (the friendly host's house-only final) and its multi21 rules tests, the "Loading…" and novemberSeven2026
    catalog rows, the Back question's texts, Play again, the rematch room, saved friendly and team lineups, clockwise seats,
    the full-roster pause, explicit saves, SaveComparison, the lobby rollback and two-player tournaments, rule by rule.
  * (stage 5, 2026-11-10) guidance and polish against the same STAGE1_COMMIT: the dailyGuide2026 and courtTap2026 catalog rows,
    tap_marked_court / tap_opponent_side_to_serve in six languages, CrossPracticeGuide, receivingSetTip, the court-tap help and
    tutorial texts, the Daily controls line and HUD, tutorial navigation, the result card's readable lettering, the steady point
    highlight, tournament tables, spacing (PongSpacing), status-line alignment, the team scoreboard padding and the larger button
    lettering, rule by rule; and the iOS-only translations of MPTextIOS (owner decision): never an Android catalog key, every
    language translated.
  * (2026-11-10, owner decision) the iOS-only fixes: a 2-seat friendly game never saves or restores a lineup, the host is not
    kept behind the Loading page while their own Ready is needed, the new MPTextIOS rows, and no MultiPong interface text that
    falls back to English in Spanish, Arabic, Hindi or Dutch (every English literal resolves to a row; no EN/HE-only call site).

With --android <path to the MinikCrossPong checkout>, it also (stage 5: every Android file read as committed at ANDROID_COMMIT
with `git show`, so a working tree ahead of it or checked out with CRLF line endings changes nothing)
  * re-hashes every Android file listed in the handoff document: the committed blobs of ANDROID_COMMIT, including the files
    listed in its "working-tree files" sections (the files the audit compares);
  * compares MultiPong/MPTextCatalog.swift row by row with the Android AppText.kt;
  * compares every string of values-es, -ar, -hi and -nl strings.xml (Android getString) with the text MPText shows for its
    English text: the catalog row, or MPText.resourceTexts where Android's resource text differs;
  * compares every string of values*/journey.xml (5c1aa4d) and values*/issue_review.xml with MPText.journeyTexts / issueTexts.

With --android and --write-catalog it regenerates MultiPong/MPTextCatalog.swift from the Android AppText.kt instead of
comparing (then run the audit again).

Usage: python3 Scripts/audit-multi-pong.py [--android C:/Projects/MinikCrossPong [--write-catalog]]
"""
import argparse
import hashlib
import html
import json
import pathlib
import re
import subprocess
import sys
import unicodedata

ROOT = pathlib.Path(__file__).resolve().parent.parent
DOC = ROOT / 'docs' / 'multi-pong-ios-handoff.md'
CATALOG = ROOT / 'MultiPong' / 'MPTextCatalog.swift'
# Stage 5 (2026-11-10): every app-side change of 47ad0c9..dd94c09 is on iOS, so the audit follows dd94c09 in full.
# The v36 round (2026-12-07, the strip step): the hash list follows the round's final commit 1600b08 (docs: "SHA-256 of the Android
# files used at 1600b08").
ANDROID_COMMIT = '1600b087eed420b2f78f88e4a48a5ca23a3ba6a5'
APP_TEXT = 'app/src/main/java/com/appsbybros/minik/localization/AppText.kt'
STRINGS = 'app/src/main/res/values{}/strings.xml'
JOURNEY = 'app/src/main/res/values{}/journey.xml'
# 7254ab2: the issue-report fixes' resource strings (MPText.issueTexts).
ISSUE = 'app/src/main/res/values{}/issue_review.xml'
# Android resource folders of the app languages (Hebrew is values-iw).
FOLDERS = {'he': '-iw', 'es': '-es', 'ar': '-ar', 'hi': '-hi', 'nl': '-nl'}
# Android strings that are not catalog rows: the app name, "Minik" and two format-only strings, the same in every language.
STRINGS_WITHOUT_ROW = {'app_name', 'minik', 'guide_progress', 'guide_live'}
# Android 0e834a7 ended the catalog row of these strings.xml texts with a period (the team games show it through tr); the classic
# court's status keeps the resource text, which iOS Multi shows nowhere (its classic status is Sources/PingPongScene's).
STRINGS_ROW_WITH_PERIOD = {'move_paddle'}
# Catalog keys of the stage checks (read at dd94c09) that Android 0e834a7 ended with a period.
FEEDBACK_PERIOD_KEYS = {'Swipe up through the bounced ball to smash'}
# v36 (2026-12-06): strings Android no longer reads (no R.string use at 0a88c47) whose resource text kept a name the catalog has
# since changed: R.string.starter still says "Inicial", "Starter"… while the catalog's "Starter" row is "Relajado", "Ontspannen"…
V36_UNREAD_STRINGS = {'starter'}
LANGUAGES = ['en', 'he', 'ar', 'es', 'hi', 'nl']
COLUMNS = ['es', 'ar', 'hi', 'nl']
BACKSLASH = chr(92)
failures = []


def check(condition, message):
    if not condition:
        failures.append(message)


def read(rel):
    return (ROOT / rel).read_text(encoding='utf-8')


def balanced(text):
    """Bracket balance outside strings and comments (Swift string interpolation aware)."""
    pairs = {')': '(', ']': '[', '}': '{'}
    stack, i, n = [], 0, len(text)
    in_string = multi = False
    interpolation = []
    while i < n:
        c = text[i]
        if multi:
            if text.startswith('"""', i):
                multi, i = False, i + 3
                continue
            i += 1
            continue
        if in_string:
            if c == BACKSLASH and i + 1 < n and text[i + 1] == '(':
                interpolation.append(len(stack))
                stack.append('(')
                in_string, i = False, i + 2
                continue
            if c == BACKSLASH:
                i += 2
                continue
            if c == '"':
                in_string = False
            i += 1
            continue
        if text.startswith('//', i):
            j = text.find('\n', i)
            i = n if j < 0 else j
            continue
        if text.startswith('/*', i):
            j = text.find('*/', i)
            i = n if j < 0 else j + 2
            continue
        if text.startswith('"""', i):
            multi, i = True, i + 3
            continue
        if c == '"':
            in_string, i = True, i + 1
            continue
        if c in '([{':
            stack.append(c)
        elif c in ')]}':
            if not stack or stack[-1] != pairs[c]:
                return False
            stack.pop()
            if c == ')' and interpolation and interpolation[-1] == len(stack):
                interpolation.pop()
                in_string = True
        i += 1
    return not stack and not in_string and not multi


def android_file(android, rel):
    """An Android file as committed at ANDROID_COMMIT (stage 5): the audit reads `git show`, so a working tree that is ahead of
    ANDROID_COMMIT, or one checked out with CRLF line endings, cannot change what it compares."""
    result = subprocess.run(['git', '-C', str(android), 'show', f'{ANDROID_COMMIT}:{rel}'], capture_output=True)
    if result.returncode != 0:
        raise OSError(f'{rel} is missing at {ANDROID_COMMIT[:7]}')
    return result.stdout


def android_text(android, rel):
    return android_file(android, rel).decode('utf-8')


def documented_hashes():
    """(committed blobs at ANDROID_COMMIT, working-tree files) listed under the document's SHA-256 headings."""
    committed, worktree = {}, {}
    target = committed
    for line in DOC.read_text(encoding='utf-8').splitlines():
        if line.startswith('#'):
            if 'SHA-256' in line:
                target = worktree if 'working-tree' in line else committed
            continue
        m = re.fullmatch(r'([0-9a-f]{64})  (\S.*)', line.strip())
        if m:
            target[m.group(2)] = m.group(1)
    return committed, worktree


# ---- text catalog (Android AppText.kt <-> MultiPong/MPTextCatalog.swift) ---------------------------------------------

def kotlin_string(s, i):
    """The Kotlin string literal at s[i] == '"' (no templates allowed) and the index after it."""
    i += 1
    out = []
    simple = {'n': '\n', 't': '\t', 'r': '\r', '"': '"', "'": "'", BACKSLASH: BACKSLASH, '$': '$', 'b': '\b'}
    while True:
        c = s[i]
        if c == '"':
            return ''.join(out), i + 1
        if c == BACKSLASH:
            e = s[i + 1]
            if e in simple:
                out.append(simple[e])
                i += 2
            elif e == 'u':
                out.append(chr(int(s[i + 2:i + 6], 16)))
                i += 6
            else:
                raise ValueError(f'unknown Kotlin escape \\{e}')
            continue
        if c == '$' and (s[i + 1].isalpha() or s[i + 1] in '_{'):
            raise ValueError('a Kotlin string template in AppText: ' + s[i - 20:i + 20])
        out.append(c)
        i += 1


def android_rows(text):
    """[(chunk, key, [es, ar, hi, nl])] in AppText order: the row groups in the order `rows` adds them (5c1aa4d puts
    receptionAssistance2026 first and journey2026 last; a later group's value wins for a repeated key, as in Kotlin).
    Kotlin's `Map + Map` keeps a repeated key at its first position with the later value (47ad0c9 repeats one template key in
    issueV8Review2026), so the rows are merged the same way and the catalog has every key once."""
    rows = []
    groups = {}
    for m in re.finditer(r'private fun (\w+)\(\)(?::Map<String,List<String>>)?\s*=\s*mapOf\(', text):
        groups[m.group(1)] = m.end()
    order = re.search(r'private val rows:Map<String,List<String>> by lazy \{([^}]*)\}', text)
    names = re.findall(r'(\w+)\(\)', order.group(1)) if order else sorted(groups, key=lambda n: groups[n])
    for name in names:
        if name not in groups:
            raise ValueError('AppText rows name an unknown group: ' + name)
        i = groups[name]
        while True:
            while text[i] in ' \r\n\t,':
                i += 1
            if text[i] == ')':
                break
            key, i = kotlin_string(text, i)
            to = re.compile(r'\s*to\s*listOf\(').match(text, i)
            if not to:
                raise ValueError('unexpected AppText row near ' + text[i:i + 60])
            i = to.end()
            values = []
            while True:
                while text[i] in ' \r\n\t,':
                    i += 1
                if text[i] == ')':
                    i += 1
                    break
                value, i = kotlin_string(text, i)
                values.append(value)
            rows.append((name, key, values))
    merged, seen = [], {}
    for name, key, values in rows:
        if key in seen:
            merged[seen[key]] = (merged[seen[key]][0], key, values)
        else:
            seen[key] = len(merged)
            merged.append((name, key, values))
    return merged


def swift_literal(value):
    out = ['"']
    for c in value:
        code = ord(c)
        if c == BACKSLASH:
            out.append(BACKSLASH * 2)
        elif c == '"':
            out.append(BACKSLASH + '"')
        elif c == '\n':
            out.append(BACKSLASH + 'n')
        elif c == '\r':
            out.append(BACKSLASH + 'r')
        elif c == '\t':
            out.append(BACKSLASH + 't')
        elif 0xD800 <= code <= 0xDFFF:
            raise ValueError('a lone surrogate in AppText')
        elif unicodedata.category(c) in ('Cc', 'Cf', 'Zl', 'Zp'):
            out.append(BACKSLASH + 'u{%X}' % code)
        else:
            out.append(c)
    out.append('"')
    return ''.join(out)


def parse_swift_string(s, i):
    """A literal written by swift_literal at s[i] == '"' and the index after it."""
    i += 1
    out = []
    simple = {'n': '\n', 'r': '\r', 't': '\t', '"': '"', BACKSLASH: BACKSLASH, '0': '\0', "'": "'"}
    while True:
        c = s[i]
        if c == '"':
            return ''.join(out), i + 1
        if c == '\n':
            raise ValueError('a line break inside a catalog literal')
        if c == BACKSLASH:
            e = s[i + 1]
            if e in simple:
                out.append(simple[e])
                i += 2
            elif e == 'u' and s[i + 2] == '{':
                j = s.index('}', i)
                out.append(chr(int(s[i + 3:j], 16)))
                i = j + 1
            else:
                raise ValueError(f'unexpected Swift escape \\{e} in the catalog')
            continue
        out.append(c)
        i += 1


def swift_rows(text):
    """[(chunk, key, [values])] from MPTextCatalog.swift."""
    rows = []
    chunk = None
    for line in text.splitlines():
        m = re.match(r'\s*private static let (\w+): \[\(String, \[String\]\)\] = \[\s*$', line)
        if m:
            chunk = m.group(1)
            continue
        stripped = line.strip()
        if not stripped.startswith('("'):
            continue
        key, i = parse_swift_string(stripped, 1)
        if not stripped.startswith(', [', i):
            raise ValueError('unexpected catalog row: ' + stripped[:80])
        i += 3
        values = []
        while True:
            value, i = parse_swift_string(stripped, i)
            values.append(value)
            if stripped.startswith(', ', i):
                i += 2
                continue
            break
        if stripped[i:] not in ('])', ']),'):
            raise ValueError('unexpected catalog row end: ' + stripped[-40:])
        rows.append((chunk, key, values))
    return rows


def write_catalog(rows, source_hash, commit=ANDROID_COMMIT, source=APP_TEXT):
    chunks = []
    for chunk, _, _ in rows:
        if chunk not in chunks:
            chunks.append(chunk)
    lines = [
        '// Generated by Scripts/audit-multi-pong.py --write-catalog from the Android catalog',
        f'// {source}',
        f'// (MinikCrossPong {commit[:7]}, SHA-256 {source_hash}).',
        '// Do not edit by hand: regenerate it from the Android file.',
        '',
        '/// Android `AppText` rows in their Android order: the English key, then its Spanish, Arabic, Hindi and Dutch texts',
        '/// (`MPText.columns`). `{0}`, `{1}`… stand for the names and numbers inside a text. Read through `MPText`.',
        'enum MPTextCatalog {',
        '    static let rows: [(String, [String])] = Array([',
        '        ' + ', '.join(chunks),
        '    ].joined())',
    ]
    # A no-break space is written as an escape, so the file never hides one (Android 1600b08: "Settings\u00A0⚙").
    def literal(value):
        return swift_literal(value).replace('\u00a0', BACKSLASH + 'u{00A0}')
    for chunk in chunks:
        lines.append(f'    private static let {chunk}: [(String, [String])] = [')
        body = [r for r in rows if r[0] == chunk]
        for index, (_, key, values) in enumerate(body):
            comma = ',' if index < len(body) - 1 else ''
            lines.append('        (' + literal(key) + ', [' + ', '.join(literal(v) for v in values) + '])' + comma)
        lines.append('    ]')
    lines.append('}')
    CATALOG.write_bytes(('\n'.join(lines) + '\n').encode('utf-8'))


# ---- v36 round (2026-12-06/07): the catalog follows Android 1600b08, whose rows live in six Kotlin files -------------------

# The Android commit the catalog is generated from: the v36 round's final commit (the landscape strip, online and camera merges
# 5d4719b, df0d02f and 7a00c49; its code is the same as 7a00c49's). ANDROID_COMMIT moved there with it (the strip step, the last
# of the round).
# Store setup round 2 (2026-12-25): the catalog follows Android 0e834a7 (the 13 December feedback: sentences end with a period,
# the owner's serve text, "Tournament finished." and the gendered winner label, "The screen is loading…"), FEEDBACK_COMMIT below.
CATALOG_COMMIT = '0e834a74cfa1205c7f5738365ca25789a1c20dde'
# AppText.kt and the files of the row groups it adds with `+` (Android 4c4a339, the v36 rules and camera rounds, 84008a8 and
# df0d02f's online elimination texts).
CATALOG_FILES = [APP_TEXT] + ['app/src/main/java/com/appsbybros/minik/localization/' + name + '.kt'
                              for name in ('AppTextLanguages1206', 'AppTextRulesV36', 'AppTextCameraV36', 'AppTextFriendlyExit1206',
                                           'AppTextOnline1206')]
CATALOG_SOURCE = 'app/src/main/java/com/appsbybros/minik/localization/AppText*.kt (six files)'


def kotlin_without_comments(text):
    """Kotlin source with its // and /* */ comments removed (string literals kept), so that android_rows reads row groups that
    carry section comments between their rows."""
    out, i, n = [], 0, len(text)
    while i < n:
        if text[i] == '"':
            j = i + 1
            while text[j] != '"':
                j += 2 if text[j] == BACKSLASH else 1
            out.append(text[i:j + 1])
            i = j + 1
        elif text.startswith('//', i):
            j = text.find('\n', i)
            i = n if j < 0 else j
        elif text.startswith('/*', i):
            j = text.find('*/', i)
            i = n if j < 0 else j + 2
        else:
            out.append(text[i])
            i += 1
    return ''.join(out)


def android_catalog_v36(android):
    """(rows, SHA-256 of the six files' bytes in CATALOG_FILES order) of the Android catalog at CATALOG_COMMIT: AppText.kt's
    `rows` order, with the `internal fun` groups of the other five files read like AppText.kt's own private groups."""
    blobs = []
    for rel in CATALOG_FILES:
        result = subprocess.run(['git', '-C', str(android), 'show', f'{CATALOG_COMMIT}:{rel}'], capture_output=True)
        if result.returncode != 0:
            raise OSError(f'{rel} is missing at {CATALOG_COMMIT[:7]}')
        blobs.append(result.stdout)
    digest = hashlib.sha256(b''.join(blobs)).hexdigest()
    text = '\n'.join(kotlin_without_comments(b.decode('utf-8')) for b in blobs)
    text = re.sub(r'\binternal fun (\w+)\(\)', r'private fun \1()', text)
    return android_rows(text), digest


def placeholders(value):
    return set(int(n) for n in re.findall(r'\{([0-9]+)\}', value))


def check_catalog(rows):
    keys = [key for _, key, _ in rows]
    check(len(rows) > 0, 'MPTextCatalog.swift has no rows')
    check(len(keys) == len(set(keys)), 'MPTextCatalog.swift has duplicate keys')
    for _, key, values in rows:
        check(len(values) == len(COLUMNS), f'catalog row without {len(COLUMNS)} columns: {key[:60]!r}')
        for column, value in zip(COLUMNS, values):
            check(value.strip() != '', f'blank {column} text for {key[:60]!r}')
            check(placeholders(value) <= placeholders(key), f'{column} text uses a placeholder its key lacks: {key[:60]!r}')


# ---- Android strings.xml (getString) <-> MPText.resourceTexts ---------------------------------------------------------

def literal_at(row, i):
    """The Swift string literal that must start at row[i] and the index after it."""
    if not row.startswith('"', i):
        raise ValueError('a string literal was expected: ' + row[:80])
    return parse_swift_string(row, i)


def resource_overrides(text):
    """MPText.resourceTexts of MPText.swift: {(English text, language): Android resource text}."""
    if re.search(r'static let resourceTexts: \[String: \[String: String\]\] = \[:\]', text):
        return {}
    block = re.search(r'static let resourceTexts: \[String: \[String: String\]\] = \[\n(.*?)\n    \]\n', text, re.S)
    if not block:
        raise ValueError('MPText.resourceTexts is missing')
    overrides = {}
    for line in block.group(1).splitlines():
        row = line.strip()
        if not row or row.startswith('//'):
            continue
        key, i = literal_at(row, 0)
        if not row.startswith(': [', i):
            raise ValueError('unexpected MPText.resourceTexts row: ' + row[:80])
        i += 3
        while True:
            lang, i = literal_at(row, i)
            if not row.startswith(': ', i):
                raise ValueError('unexpected MPText.resourceTexts row: ' + row[:80])
            value, i = literal_at(row, i + 2)
            overrides[(key, lang)] = value
            if not row.startswith(', ', i):
                break
            i += 2
        if row[i:] not in (']', '],'):
            raise ValueError('unexpected MPText.resourceTexts row end: ' + row[-40:])
    return overrides


def check_overrides(overrides, table, sources):
    """Every MPText.resourceTexts entry is a real difference of a catalog row, shown through MPText.resource only."""
    for (key, lang), value in sorted(overrides.items()):
        check(key in table, f'MPText.resourceTexts: {key[:60]!r} is not a catalog key')
        check(lang in COLUMNS, f'MPText.resourceTexts: {lang!r} is not a catalog language')
        check(value.strip() != '', f'MPText.resourceTexts: blank {lang} text for {key[:60]!r}')
        if key in table and lang in COLUMNS:
            check(value != table[key][COLUMNS.index(lang)], f'MPText.resourceTexts repeats the catalog {lang} text of {key[:60]!r}')
    for key in sorted({key for key, _ in overrides}):
        literal = swift_literal(key)
        check(f'MPText.resource({literal},' in sources, f'{key[:60]!r} is not shown through MPText.resource')
        check(f't({literal},' not in sources, f'{key[:60]!r} is also shown through t(), without its resource text')


def android_strings(text):
    """{name: text} of an Android strings.xml: XML entities and backslash escapes decoded, unescaped double quotes dropped."""
    found = {}
    for m in re.finditer(r'<string name="([^"]+)"[^>]*>(.*?)</string>', text, re.S):
        raw = html.unescape(m.group(2))
        out, i = [], 0
        while i < len(raw):
            c = raw[i]
            if c == BACKSLASH and i + 1 < len(raw):
                e = raw[i + 1]
                if e == 'u':
                    out.append(chr(int(raw[i + 2:i + 6], 16)))
                    i += 6
                    continue
                out.append({'n': '\n', 't': '\t'}.get(e, e))
                i += 2
                continue
            if c != '"':
                out.append(c)
            i += 1
        found[m.group(1)] = ''.join(out)
    return found


def check_resources(android, table, overrides):
    """Android's translated strings.xml (shown with getString) against what MPText shows for the same English text: the
    catalog row, or MPText.resourceTexts where the two differ. Returns the number of strings compared."""
    english = android_strings(android_text(android, STRINGS.format('')))
    used, compared = set(), 0
    for column, lang in enumerate(COLUMNS):
        local = android_strings(android_text(android, STRINGS.format('-' + lang)))
        check(sorted(local) == sorted(english), f'values-{lang}/strings.xml and values/strings.xml name different strings')
        for name, value in sorted(local.items()):
            key = english.get(name)
            if key not in table and name in STRINGS_ROW_WITH_PERIOD:
                check(key + '.' in table, f'values-{lang} string {name}: the catalog has no row {key + "."!r}')
                continue
            if key not in table:
                check(name in STRINGS_WITHOUT_ROW and value == key, f'values-{lang} string {name} is not a catalog row')
                continue
            if name in V36_UNREAD_STRINGS:
                continue
            expected = table[key][column]
            if (key, lang) in overrides:
                used.add((key, lang))
                expected = overrides[(key, lang)]
            check(value == expected, f'values-{lang} {name}: Android shows {value!r}, MPText {expected!r}')
            compared += 1
    check(used == set(overrides), 'MPText.resourceTexts has a text that no Android strings.xml has')
    return compared


def journey_texts(text, name='journeyTexts'):
    """MPText.journeyTexts (or MPText.issueTexts) of MPText.swift: {(English text, language): text}."""
    block = re.search(r'static let ' + name + r': \[String: \[String: String\]\] = \[\n(.*?)\n    \]\n', text, re.S)
    if not block:
        raise ValueError(f'MPText.{name} is missing')
    texts = {}
    for line in block.group(1).splitlines():
        row = line.strip()
        if not row or row.startswith('//'):
            continue
        key, i = literal_at(row, 0)
        if not row.startswith(': [', i):
            raise ValueError('unexpected MPText.journeyTexts row: ' + row[:80])
        i += 3
        while True:
            lang, i = literal_at(row, i)
            value, i = literal_at(row, i + 2)
            texts[(key, lang)] = value
            if not row.startswith(', ', i):
                break
            i += 2
    return texts


def check_journey(android, texts, files=None, name='journeyTexts'):
    """Android values*/journey.xml (or issue_review.xml) against MPText.journeyTexts (issueTexts). Returns the number compared."""
    files = files or JOURNEY
    english = android_strings(android_text(android, files.format('')))
    compared = 0
    for string, key in sorted(english.items()):
        for lang, folder in FOLDERS.items():
            local = android_strings(android_text(android, files.format(folder)))
            check(texts.get((key, lang)) == local.get(string), f'{files.format(folder)} {string} ({lang}): Android shows {local.get(string)!r}, MPText {texts.get((key, lang))!r}')
            compared += 1
    check(len(texts) == compared, f'MPText.{name} has a text that no Android {files} has')
    return compared


# ---- Stage 1 (2026-11-09): Starter and the final duel, checked against Android STAGE1_COMMIT -----------------------------
# These checks read the Android sources of the stage-1 behaviour at STAGE1_COMMIT with `git show`, so uncommitted Android work
# cannot change them. STAGE1_COMMIT stays at dd94c09 after the v36 round (ANDROID_COMMIT moved to 1600b08 for the hash lists);
# the pins that v36 replaced say so where they were.

STAGE1_COMMIT = 'dd94c0946783360826e43014b20b1bd9c74549b3'
KT = 'app/src/main/java/com/appsbybros/minik/pingpong/'
# Android Difficulty -> iOS MPLevel (the same ordinals).
DIFFICULTY_LEVEL = {'STARTER': 'easy', 'EASY': 'medium', 'MEDIUM': 'hard', 'HARD': 'superHard', 'BEGINNER': 'beginner'}


def android_blob(android, rel):
    result = subprocess.run(['git', '-C', str(android), 'show', f'{STAGE1_COMMIT}:{rel}'], capture_output=True)
    if result.returncode != 0:
        raise OSError(f'{rel} is missing at {STAGE1_COMMIT[:7]}')
    return result.stdout.decode('utf-8')


def kotlin_pairs(text, starter=r'\btr\(', two=True):
    """Every `tr("en", "he")` (or AppText.t("en","he",…)) of a Kotlin source as decoded (en, he) pairs."""
    pairs = []
    for m in re.finditer(starter, text):
        i = m.end()
        while text[i] in ' \t':
            i += 1
        if text[i] != '"':
            continue
        try:
            en, i = kotlin_string(text, i)
            if not two:
                pairs.append((en, None))
                continue
            while text[i] in ' \t,\r\n':
                i += 1
            if text[i] != '"':
                continue
            he, _ = kotlin_string(text, i)
        except ValueError:
            continue  # a text with a Kotlin template is not one of the compared texts
        pairs.append((en, he))
    return pairs


def number(value):
    return float(value if not value.startswith('.') else '0' + value)


def swift_pair(en, he):
    return swift_literal(en) + ', ' + swift_literal(he)


def has_pair(sources, en, he):
    """A Swift call site with the English and Hebrew text next to each other (a line break may separate them). A pair Android
    0e834a7 no longer has in the files it changed (FEEDBACK_SUPERSEDED) counts as found: check_feedback_1213 compares those files'
    pairs at 0e834a7 instead."""
    if (en, he) in FEEDBACK_SUPERSEDED:
        return True
    return re.search(re.escape(swift_literal(en)) + r',\s*' + re.escape(swift_literal(he)), sources) is not None


def check_stage1(android, sources):
    """Starter (b0cdeb3) and the elimination final on the cross table (1fc4bc2, b0cdeb3, 452d82c) against Android."""
    engine = android_blob(android, KT + 'cross/CrossEngine.kt')
    ios_engine = read('MultiPong/CrossEngine.swift')
    # The control levels in Kotlin `entries` order, their wire values and their Difficulty.
    enum = re.search(r'enum class CrossControl\(val choice: Int, val difficulty: Difficulty\) \{\s*(.*?);', engine, re.S)
    levels = re.findall(r'(\w+)\((\d+), Difficulty\.(\w+)\)', enum.group(1)) if enum else []
    check([name for name, _, _ in levels] == ['BEGINNER', 'STANDARD', 'PRO', 'STARTER'], f'Android CrossControl entries changed: {levels}')
    cases = re.search(r'enum CrossControl: CaseIterable \{\s*case ([a-z, ]+)\r?\n', ios_engine)
    check(cases and [c.strip() for c in cases.group(1).split(',')] == [n.lower() for n, _, _ in levels],
          'CrossControl cases differ from the Android entries order')
    for name, choice, difficulty in levels:
        case = name.lower()
        check(f'case .{case}: return {choice}\r\n' in ios_engine or f'case .{case}: return {choice}\n' in ios_engine,
              f'CrossControl.{case}.choice is not {choice}')
        check(f'case .{case}: return .{DIFFICULTY_LEVEL[difficulty]}' in ios_engine, f'CrossControl.{case}.level is not Difficulty.{difficulty}')
    # Starter's input forgiveness and stroke.
    tuning = re.search(r'if\(control==CrossControl\.STARTER\)it\.copy\(tapSpatialTolerance=([.\d]+),tapTimingWindow=([.\d]+)\)', engine)
    ios_tuning = re.search(r'if control == \.starter \{ own\.tapSpatialTolerance = ([.\d]+); own\.tapTimingWindow = ([.\d]+) \}', ios_engine)
    check(tuning and ios_tuning and [number(v) for v in tuning.groups()] == [number(v) for v in ios_tuning.groups()],
          'Starter tap tolerance/timing differ from Android')
    # v36 (Android 0b03418) replaced the stage-1 local strokes and the travelling-ball tap depth: check_v36_game compares
    # LOCAL_WINDUP, localStroke and the tap window around the planned contact with Android 0a88c47.
    for kotlin, swift in [('CrossControl.STANDARD, CrossControl.STARTER -> if (point != null && geometry.inStrikeZone(local, point)) {',
                           'case .standard, .starter:'),
                          ('else if(velocity.length>.08 && predictedReceiver==local)tap(local,point)',
                           'else if velocity.length > 0.08 && predictedReceiver == local { tap(local, point) }')]:
        # v36 (0b03418): a tap no longer begins the swing or waits for a tap timing window (check_v36_game).
        check(kotlin in engine, f'Android CrossEngine changed: {kotlin[:70]}')
        check(swift in ios_engine, f'CrossEngine.swift lacks the Android rule: {swift[:70]}')
    # ControlChoice: the normalisation, the picker order and the titles.
    choice = android_blob(android, KT + 'multiplayer/ControlChoice.kt')
    check('fun normalize(value:Int)=when(value){0,2->0;1->1;3->3;else->4}' in choice, 'Android ControlChoice.normalize changed')
    physics = read('MultiPong/MPPhysics.swift')
    check(re.search(r'case 0, 2: return \.easy\s+case 1: return \.medium\s+case 3: return \.superHard\s+default: return \.beginner', physics),
          'MPLevel.control differs from Android ControlChoice.normalize')
    titles = {n: (en, he) for n, en, he in re.findall(r'(\d)->AppText\.t\("([^"]+)","([^"]+)",hebrew\)', choice)}
    knockout = read('MultiPong/MPKnockout.swift')
    level_of = {'1': 'medium', '0': 'easy', '3': 'superHard'}
    check(sorted(titles) == ['0', '1', '3'], f'Android ControlChoice.title changed: {titles}')
    for n, (en, he) in titles.items():
        check(f'case .{level_of[n]}: return MPText.t({swift_pair(en, he)}, he)' in knockout, f'MPControlChoice.title({n}) differs from Android')
    beginner = re.search(r'else->AppText\.t\("([^"]+)","([^"]+)",hebrew\)', choice)
    check(beginner and f'default: return MPText.t({swift_pair(*beginner.groups())}, he)' in knockout, 'MPControlChoice.title(Beginner) differs from Android')
    values = re.search(r'static let values = \[([\d, ]+)\]', knockout)
    for rel in (KT + 'multiplayer/PlayActivity.kt', KT + 'cross/CrossActivity.kt'):
        source = android_blob(android, rel)
        found = re.search(r'val controlValues ?= ?listOf\(([\d, ]+)\)', source)
        check(found and values and [int(v) for v in found.group(1).split(',')] == [int(v) for v in values.group(1).split(',')],
              f'MPControlChoice.values differs from {rel.rsplit("/", 1)[-1]} controlValues')
    check('ForEach(MPControlChoice.values' in read('MultiPong/ModernPongView.swift') and 'ForEach(MPControlChoice.values' in read('MultiPong/ModernPongRooms.swift'),
          'a control picker does not list MPControlChoice.values')
    # The Starter texts (EN/HE at the call sites) and Android's resource text in all six languages.
    starter_texts = set()
    for rel in ('cross/CrossText.kt', 'cross/CrossTutorial.kt', 'cross/CrossActivity.kt'):
        source = android_blob(android, KT + rel)
        for line in source.splitlines():
            if 'CrossControl.STARTER ->' in line:
                starter_texts.update(p for p in kotlin_pairs(line, r'\b(?:tr|AppText\.t)\('))
        if rel.endswith('CrossActivity.kt'):
            starter_texts.update(p for p in kotlin_pairs(source) if p[0].startswith('Starter gives you more time'))
    check(len(starter_texts) == 3, f'Android Starter texts changed: {sorted(starter_texts)}')
    for en, he in sorted(starter_texts):
        # v36 (Android 0b03418) reworded the Starter return hint; check_screens_v36 checks the new text.
        if en in V36_REPLACED_STARTER:
            check(swift_literal(V36_REPLACED_STARTER[en]) in sources and en not in sources, f'MultiPong lacks the v36 Starter text {V36_REPLACED_STARTER[en][:50]!r}')
            continue
        check(has_pair(sources, en, he), f'MultiPong lacks the Android Starter text {en[:50]!r}')
    issue = journey_texts(read('MultiPong/MPText.swift'), 'issueTexts')
    english = android_strings(android_blob(android, ISSUE.format(''))).get('control_starter_only')
    check(english is not None and f'MPText.issue({swift_literal(english)})' in sources, 'the Starter help (control_starter_only) is not shown')
    for lang, folder in FOLDERS.items():
        local = android_strings(android_blob(android, ISSUE.format(folder))).get('control_starter_only')
        check(local is not None and issue.get((english, lang)) == local, f'control_starter_only ({lang}): Android {local!r}, MPText {issue.get((english, lang))!r}')
    # The final duel: Android's texts at the iOS call sites, the catalog rows they use and the rules.
    play = android_blob(android, KT + 'multiplayer/PlayActivity.kt')
    match_activity = android_blob(android, KT + 'multiplayer/PrivateMatchActivity.kt')
    wanted = {'Finalists: ': play, 'Watch final duel': play, 'Watching the final duel. ': match_activity}
    for en, source in wanted.items():
        pair = sorted({p for p in kotlin_pairs(source) if p[0] == en})
        check(len(pair) == 1 and has_pair(sources, *pair[0]), f'MultiPong lacks the Android text {en!r}')
    expected_rows = [r for r in android_rows(android_blob(android, APP_TEXT)) if r[0] == 'novemberSix2026']
    catalog = [r for r in swift_rows(CATALOG.read_text(encoding='utf-8')) if r[0] == 'novemberSix2026']
    check(len(expected_rows) == 3 and catalog == expected_rows, 'the catalog rows novemberSix2026 differ from the Android AppText.kt')
    rules = [
        (KT + 'multiplayer/CrossFixture.kt', 'm.players.size == 2 -> CrossGoal.WIN', 'MultiPong/MPGroupMatch.swift', 'if m.players.count == 2 { return .win }'),
        (KT + 'multiplayer/CrossFixture.kt', 'fun usesCross(m: MatchRecord) = m.players.size >= 3 || PongRules.isDuel(m)', 'MultiPong/MPGroupMatch.swift',
         'static func usesCross(_ m: MPFixture) -> Bool { m.players.count >= 3 || MPRules.isDuel(m) }'),
        (KT + 'multiplayer/PongModels.kt', 'if(houseOnly(s,duel)&&s.kind!=SessionKind.FRIENDLY)simulated(s,duel) else duel', 'MultiPong/MPMultiplayerModels.swift',
         'houseOnly(s, duel) && s.kind != .friendly ? simulated(s, duel) : duel'),
        (KT + 'multiplayer/PongModels.kt', 'fun spectatedDuel(s:Session,m:MatchRecord,uid:String)=s.kind==SessionKind.FRIENDLY&&s.host==uid&&isDuel(m)&&houseOnly(s,m)&&s.humanMember(uid)',
         'MultiPong/MPMultiplayerModels.swift', 's.kind == .friendly && s.host == uid && isDuel(m) && houseOnly(s, m) && s.human(uid)'),
        (KT + 'multiplayer/PongModels.kt', 'return s.copy(matches=s.matches+(id to m.copy(phase=MatchPhase.PLAYING,starts=1)))', 'MultiPong/MPMultiplayerModels.swift',
         'm.phase = .playing; m.starts = 1'),
        (KT + 'cross/CrossMatch.kt', 'classicWinByTwo=seats.size==2 && control.difficulty.needsTwoPointLead && goal!=CrossGoal.TIEBREAK', 'MultiPong/CrossMatch.swift',
         'classicWinByTwo: seats.count == 2 && control.level.needsTwoPointLead && goal != .tiebreak'),
        (KT + 'cross/CrossMatch.kt', '(s.finished && goal==CrossGoal.TOP_TWO && it in s.placement.drop(2) && s.placement.take(2).none { f->f in s.eliminated })',
         'MultiPong/CrossMatch.swift', 's.finished && goal == .topTwo && s.placement.dropFirst(2).contains(seat) && !s.placement.prefix(2).contains(where: { s.eliminated.contains($0) })'),
        (KT + 'cross/CrossMatch.kt', '(s.next == null || (s.transition != null && s.next.active == s.active.filter { it !in s.eliminated }', 'MultiPong/CrossMatch.swift',
         'guard s.transition != nil, n.active == s.active.filter({ !s.eliminated.contains($0) })'),
        (KT + 'cross/CrossReferee.kt', '(!winByTwo || score[gain]-score[(gain+1)%players]>=2)', 'MultiPong/CrossReferee.swift',
         '(!winByTwo || board[gain] - board[crossMod(gain + 1, players)] >= 2)'),
        (KT + 'cross/CrossReferee.kt', 's.scores.all { it>=0 && (winByTwo || it<=target) }', 'MultiPong/CrossReferee.swift',
         's.scores.allSatisfy({ $0 >= 0 && (winByTwo || $0 <= target) })'),
        (KT + 'cross/CrossLink.kt', 'if(w.number("protocol",1)==1L && record.players.size==2 && PongRules.isDuel(record)){', 'MultiPong/CrossLink.swift',
         'if CrossWire.number(w, "protocol", 1) == 1 && record.players.count == 2 && MPRules.isDuel(record) {'),
        (KT + 'cross/CrossLink.kt', 'rallyId=score.rallies+1,ralliesPlayed=score.rallies,winner=winner,', 'MultiPong/CrossLink.swift',
         'state.engine.referee.rallyId = score.rallies + 1'),
        (KT + 'multiplayer/PrivateMatchActivity.kt', 'repository.mutate(s.kind,s.code,{PongRules.ready(it,duel.id,repository.uid,true)})', 'MultiPong/MPController.swift',
         '_ = try await self.repo.mutate(kind, code) { try MPRules.ready($0, match: id, uid: uid, value: true) }'),
        (KT + 'multiplayer/PlayActivity.kt', 's.matches.values.filter {(it.contains(repo.uid)||PongRules.spectatedDuel(s,it,repo.uid))&&it.phase==MatchPhase.PLAYING}.forEach {opened.add(it.id)}',
         'MultiPong/MPController.swift', 'for m in s.matches.values where (m.contains(uid) || MPRules.spectatedDuel(s, m, uid: uid)) && m.phase == .playing { opened.insert(m.id) }'),
        (KT + 'cross/CrossCourt.kt', 'private fun drawLocalAvatar(canvas:Canvas) { drawPlayer(canvas,viewSeat) }', 'MultiPong/CrossScene.swift', 'renderPlayer(viewSeat, depth: 3)'),
    ]
    for rel, kotlin, swift_file, swift in rules:
        check(kotlin in android_blob(android, rel), f'Android {rel.rsplit("/", 1)[-1]} changed: {kotlin[:60]}')
        check(swift in read(swift_file), f'{swift_file} lacks the Android rule: {swift[:60]}')
    return len(rules) + len(levels) + len(starter_texts)


# ---- Stage 2 (2026-11-09): the court, camera and characters, checked against Android STAGE1_COMMIT ----------------------------
# The same pinned commit (dd94c09) as stage 1: the art files must be Android's bytes, and the drawing numbers, masks and polygons
# must be Android's.

STAGE2_ART = [
    ('app/src/main/assets/pong-poses/minik.png', 'Resources/MultiPongAssets.xcassets/mpx_pose_minik.imageset/mpx_pose_minik.png'),
    ('app/src/main/assets/pong-poses/minik-walk.png', 'Resources/MultiPongAssets.xcassets/mpx_pose_minik_walk.imageset/mpx_pose_minik_walk.png'),
    ('app/src/main/assets/pong-poses/atlas.json', 'Resources/MultiPongAssets.xcassets/mpx_pose_atlas.dataset/atlas.json'),
]


def android_bytes(android, rel):
    result = subprocess.run(['git', '-C', str(android), 'show', f'{STAGE1_COMMIT}:{rel}'], capture_output=True)
    if result.returncode != 0:
        raise OSError(f'{rel} is missing at {STAGE1_COMMIT[:7]}')
    return result.stdout


def kotlin_polygons(block):
    """Every floatArrayOf(...) of a Kotlin block as a list of numbers."""
    return [[number(v.strip().rstrip('f')) for v in arrays.split(',')] for arrays in re.findall(r'floatArrayOf\(([^)]*)\)', block)]


def swift_number_lists(block):
    """Every innermost [n, n, ...] of a Swift literal as a list of numbers."""
    return [[number(v.strip()) for v in inner.split(',')] for inner in re.findall(r'\[([-\d., ]+)\]', block)]


def check_stage2(android, sources):
    """Court size and camera, character art and occlusion, table depth and the foreground foliage (Android 257e058 … fcfd6b2)."""
    compared = 0
    # Art: byte for byte.
    for rel, ios in STAGE2_ART:
        check(android_bytes(android, rel) == (ROOT / ios).read_bytes(), f'{ios} differs from Android {rel} at {STAGE1_COMMIT[:7]}')
        compared += 1
    court = android_blob(android, KT + 'cross/CrossCourt.kt')
    atlas = android_blob(android, KT + 'PongPlayerAtlas.kt')
    modern = android_blob(android, KT + 'ModernCourt.kt')
    scene_layout = android_blob(android, KT + 'MatchSceneLayout.kt')
    scene = read('MultiPong/CrossScene.swift')
    classic = read('MultiPong/MPScene.swift')
    # The traced front hands: the same polygons, per character and phase.
    for name in ['minik', 'mia', 'flare', 'kyra']:
        kotlin = re.search(r'private val ' + name + r'FrontHands by lazy \{(.*?)\n \}\n', atlas, re.S)
        swift = re.search(r'private static let ' + name + r'FrontHands: \[\[\[Double\]\]\] = \[(.*?)\n    \]', scene, re.S)
        check(kotlin and swift, f'{name} front hands are missing')
        if kotlin and swift:
            phases = re.split(r'\bmask\(', kotlin.group(1)[kotlin.group(1).index('listOf('):])[1:]
            expected = [kotlin_polygons(p) for p in phases]
            actual = [swift_number_lists(p) for p in re.split(r'(?<=\]\]),\n', swift.group(1))]
            check(len(expected) == 4 and expected == actual, f'{name} front hands differ from Android')
            compared += 1
        check(f'fun draw{name.capitalize()}FrontHands' in atlas, f'Android lacks draw{name.capitalize()}FrontHands')
    # The foreground foliage polygons, portrait then landscape.
    fg = re.search(r'if\(width<=height\)\{(.*?)\}else\{(.*?)\}\n', scene_layout, re.S)
    for label, block in (('portrait', fg.group(1) if fg else ''), ('landscape', fg.group(2) if fg else '')):
        expected = [[number(v) for pair in re.findall(r'([.\d]+)f to ([.\d]+)f', poly) for v in pair] for poly in re.findall(r'polygon\(listOf\((.*?)\)\)', block)]
        swift = re.search(r'private static let ' + label + r': \[\[Double\]\] = \[(.*?)\n    \]', scene, re.S)
        check(expected and swift and expected == swift_number_lists(swift.group(1)), f'the {label} foliage differs from Android')
        compared += 1
    # The classic tabletop path (arena pixels).
    top = re.search(r'tabletop\.reset\(\)\n(.*?)tabletop\.transform', modern, re.S)
    moves = re.search(r'let outline = CGMutablePath\(\)\n(.*?)let authored', classic, re.S)
    if top and moves:
        # Kotlin moveTo/lineTo (x, y), quadTo (control, end) and RectF(left, top, right, bottom) in the Swift order: the points,
        # addQuadCurve(to: end, control:), CGRect(x, y, width, height) and the corner sizes.
        expected = []
        for call, args in re.findall(r'(moveTo|lineTo|quadTo|addRoundRect|addRect)\((.*?)\)(?:,Path|$|;|\n)', top.group(1), re.M):
            v = [number(x) for x in re.findall(r'(\d+(?:\.\d+)?)f', args)]
            if call == 'quadTo':
                v = v[2:] + v[:2]
            elif call in ('addRoundRect', 'addRect'):
                v = [v[0], v[1], v[2] - v[0], v[3] - v[1]] + v[4:]
            expected += v
        actual = [number(v) for v in re.findall(r'\b(?:x|y|width|height|cornerWidth|cornerHeight): (\d+(?:\.\d+)?)', moves.group(1))]
        check(len(expected) == 42 and expected == actual, f'the classic tabletop path differs from Android: {expected} / {actual}')
        compared += 1
    else:
        check(False, 'the classic tabletop path was not found')
    rules = [
        # Court size and the two camera views (257e058, 0285385, a9140c3). The v36 court round (Android e7fb968, 2039041, 0a88c47,
        # 91541e1) replaced the court size, the close camera and its required area: check_court_v36 compares the new ones.
        (court, 'getBoolean("close_camera",false)', read('MultiPong/MPPreferences.swift'), '"cross.closeCamera") == nil ? false'),
        (court, 'fun toggleCamera(){fullScreen=!fullScreen;context.getSharedPreferences("cross",0).edit().putBoolean("close_camera",fullScreen).apply()}',
         read('MultiPong/MPController.swift'), 'preferences.crossCloseCamera = actionCamera'),
        (android_blob(android, KT + 'multiplayer/PrivateMatchActivity.kt'), 'c.fullScreen=getSharedPreferences("cross",MODE_PRIVATE).getBoolean("close_camera",false)',
         read('MultiPong/MPController.swift'), 'court.fullScreen = preferences.crossCloseCamera'),
        # Grounded players (a9140c3).
        (court, 'val floor=project(g.fromLocal(seat,u,CrossGeometry.REACH+.05),0.0)', scene, 'let floor = project(g.fromLocal(seat, u, CrossGeometry.reach + 0.05), 0)'),
        (court, 'val inward=if(view.x>0)offsets.minOf{it.x} else offsets.maxOf{it.x}', scene, 'let inward = (view.x > 0 ? xs.min() : xs.max()) ?? 0'),
        (court, 'foot.y=floor.y+(unitScale*k(view.y)*.32).toFloat()', scene, 'foot.y = CGFloat(Double(floor.y) + unitScale * k(view.y) * 0.32)'),
        (atlas, 'val first=(f.visible.top+f.visible.height()*.60f).toInt()', scene, 'Int(top + height * Float(0.60))'),
        (atlas, 'val last=(f.visible.top+f.visible.height()*.68f).toInt()', scene, 'last = Int(top + height * Float(0.68))'),
        (atlas, 'if(alpha>=128){weight+=alpha;moment+=alpha*x}', scene, 'if a >= 128 { weight += Double(a); moment += Double(a) * Double(x) }'),
        (atlas, 'val top=(f.visible.bottom-f.visible.height()*.16f).toInt()', scene, 'Int(Float(f.visible.maxY) - Float(f.visible.height) * Float(0.16))'),
        (atlas, 'if(Color.alpha(a.image.getPixel(f.source.left+x,f.source.top+y))>=160)', scene, 'alpha.at(sourceX + x, sourceY + y) >= 160'),
        # Occlusion (0285385, 4969038, d376d64, 80fc74e, b0cdeb3, fcfd6b2) and the contact-racket filter (1fc4bc2).
        (court, 'style=Paint.Style.STROKE;strokeWidth=5*density;strokeJoin=Paint.Join.ROUND', scene, 'copy(strokingWithWidth: 5, lineCap: .butt, lineJoin: .round, miterLimit: 4)'),
        # v36 strip step (2026-12-07, Android 7a00c49 TableOcclusion): `front` is `facing == .front`.
        (court, 'val bodyMask=if(facing==PongPlayerAtlas.Facing.FRONT)tableBodyMaskShown else tableShown', scene, 'let bodyMask = front ? tableBodyMask : tablePath'),
        (court, 'if(facing==PongPlayerAtlas.Facing.FRONT && id in listOf("mia","minik","flare","kyra")){', scene,
         'if front && ["mia", "minik", "flare", "kyra"].contains(id) {'),
        (court, 'val waist=maxOf(foot.y-actorHeight*.48f,rendered.racket.y+rendered.radius*1.45f)', scene,
         'let waist = max(Double(foot.y) - actorHeight * 0.48, Double(rendered.racket.y) + rendered.radius * 1.45)'),
        (court, 'contactRackets.containsKey(it)&&engine.stroke(it).let{s->s.active&&!s.contacted && s.point.distance(engine.ballPosition)<.20}}', scene,
         'guard s.active && !s.contacted && s.point.distance(engine.ballPosition) < 0.20 else { continue }'),
        (court, 'val duration=(hit.ball.lift+sqrt(hit.ball.lift*hit.ball.lift+2*gravity*max(0.0,hit.ball.height)))/gravity', scene,
         'let duration = (hit.ball.lift + sqrt(hit.ball.lift * hit.ball.lift + 2 * gravity * max(0, hit.ball.height))) / gravity'),
        # The far name badge (9862dc6).
        (court, 'val left=g.toView(viewSeat,g.home(s)).x<-.05', scene, 'let left = homeView.x < -0.05'),
        # Store setup round 1 (2026-12-24): `ui` scales the badge on an iPad; it is 1 on a phone, as Android's density-only rule.
        (court, 'it.left-w/2-10*density else it.right+w/2+10*density,it.top+22*density', scene,
         'left ? Double(box.minX) - boxWidth / 2 - 10 * ui : Double(box.maxX) + boxWidth / 2 + 10 * ui, y: Double(box.minY) + 22 * ui'),
        # The foreground foliage (3b52d51): since Android 2039041 it is drawn before the players (check_court_v36).
        # The classic court (a9140c3, 3b52d51, 4969038, d376d64, 5375378).
        (modern, 'val footOffset=max(1627f*scale,(NearPlayerProjection.imageY(.87)*scale).toFloat()-pose.racket.y)', classic,
         'let footOffset = max(1627 * worldScale, MPNearPlayerProjection.imageY(0.87) * worldScale - Double(racket))'),
        (modern, 'max(254*scale,h-10*d-footOffset)', classic, 'top = max(254 * worldScale, h - 10 - footOffset)'),
        # v36 strip step (Android df0d02f): a waiting remote player's pose comes first (`waiting.map`).
        (modern, 'val phase=when{!stroke.active->0;!stroke.contacted->1;stroke.age<.36->2;stroke.age<.52->3;else->0}', classic,
         '(!stroke.active ? 0 : !stroke.contacted ? 1 : stroke.age < 0.36 ? 2 : stroke.age < 0.52 ? 3 : 0)'),
        (modern, 'val height=min(520f*actorScale,max(1f,(table.top-8*resources.displayMetrics.density)/.82f))', classic,
         'let height = min(520 * worldScale, max(1, (tableTop - 8) / 0.82))'),
        (modern, 'val foot=PointF(x,table.top+190f*actorScale)', classic, 'y: tableTop + 190 * worldScale)'),
        (modern, 'canvas.drawOval(foot.x-height*.24f,foot.y-height*.025f,foot.x+height*.24f,foot.y+height*.035f,paint)', classic,
         'CGRect(x: Double(foot.x) - height * 0.24, y: Double(size.height) - (Double(foot.y) + height * 0.035),\n                                                      width: height * 0.48, height: height * 0.06)'),
        (modern, 'playerAtlas.drawMinikFrontHands(canvas,facingLeft,foot,height,phase)', classic, 'atlas.frontHands("minik", mirror: facingLeft, foot: foot, height: height, phase: phase)'),
        (modern, 'intArrayOf(0xffd7f4ed.toInt(),0xff6ba9af.toInt())', classic, '[color(0xffd7f4ed), color(0xff6ba9af)]'),
        (modern, 'canvas.drawRoundRect(table.left+3*scale,table.bottom-3*scale,table.right-3*scale,table.bottom+8*scale,5*scale,5*scale,paint)', classic,
         'CGRect(x: table.minX + 3 * scale, y: table.maxY - 3 * scale, width: table.width - 6 * scale, height: 11 * scale),\n                             cornerWidth: 5 * scale, cornerHeight: 5 * scale'),
        (modern, 'paint.color=0xfff4fff9.toInt();paint.strokeWidth=3*scale;paint.strokeCap=Paint.Cap.ROUND', classic,
         'c.setStrokeColor(color(0xfff4fff9)); c.setLineWidth(3 * scale); c.setLineCap(.round)'),
        (modern, 'val behindNear=ball.y<1.12', classic, 'ballNode.zPosition = behindFar ? 3.1 : behindNear ? 3.4 : 5'),
        (modern, 'canvas.drawBitmap(bitmap(R.drawable.ping_pong_arena),null,arena,spritePaint)', classic, 'floorNode.texture = texture("ping_pong_arena")'),
        # The reception zoom's pivot: Android e7fb968 passes the classic table's centre (check_court_v36).
    ]
    for kotlin_source, kotlin, swift_source, swift in rules:
        check(kotlin in kotlin_source, f'Android changed: {kotlin[:70]}')
        check(swift in swift_source, f'iOS lacks the Android rule: {swift[:70]}')
    # The old values are gone.
    for old in ('tilt = w > h ? 0.72 : 1.28', 'CrossGeometry.reach + 0.34', 'let margin = 14.0', 'crossActionCamera', 'crossFullScreen'):
        check(old not in sources, f'MultiPong/ still has the pre-stage-2 {old}')
    check('ping_pong_arena_faded' not in classic, 'MPScene still draws the faded arena')
    return compared + len(rules)


# ---- Stage 3 (2026-11-09): playing â€” single tap, aiming, footwork and the loose ball, checked against Android STAGE1_COMMIT ----
# The same pinned commit (dd94c09): the input and post-point rules of 5375378, af84f72, ab089c5, fcfd6b2, c93e760, 6fcb446,
# d0bed3b and 971e958 must be Android's, number for number.

def check_stage3(android, sources):
    """Single-tap Standard/Starter, court-tap aiming, footwork, paddle recovery, double-tap sets and the loose ball after a point."""
    engine = android_blob(android, KT + 'cross/CrossEngine.kt')
    court = android_blob(android, KT + 'cross/CrossCourt.kt')
    shots = android_blob(android, KT + 'cross/CrossShots.kt')
    pose = android_blob(android, KT + 'cross/CrossPaddlePose.kt')
    practice = android_blob(android, KT + 'cross/CrossPractice.kt')
    loose = android_blob(android, KT + 'LooseBall.kt')
    modern = android_blob(android, KT + 'ModernGame.kt')
    modern_court = android_blob(android, KT + 'ModernCourt.kt')
    ios_engine = read('MultiPong/CrossEngine.swift')
    ios_scene = read('MultiPong/CrossScene.swift')
    ios_shots = read('MultiPong/CrossShots.swift')
    ios_pose = read('MultiPong/CrossPaddlePose.swift')
    ios_practice = read('MultiPong/CrossPractice.swift')
    ios_loose = read('MultiPong/MPLooseBall.swift')
    ios_classic = read('MultiPong/MPEngine.swift')
    ios_classic_scene = read('MultiPong/MPScene.swift')
    rules = [
        # The cross engine: footwork reach (6fcb446, 971e958), the double tap (971e958), court-tap aiming (d0bed3b), Standard aiming
        # (fcfd6b2), paddle recovery (d0bed3b) and the loose ball (5375378, af84f72).
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (engine, 'it.v in CrossGeometry.STRIKE_NEAR..CrossGeometry.STRIKE_FAR &&\n            it.u in -CrossGeometry.STRIKE_HALF..localFootworkRight',
         ios_engine, 'at.v >= CrossGeometry.strikeNear && at.v <= CrossGeometry.strikeFar && at.u >= -CrossGeometry.strikeHalf && at.u <= localFootworkRight'),
        (engine, 'private fun rest(local: Int, point: Vec) {\n        if (!inFootworkZone(local, point)) return', ios_engine,
         'private func rest(_ local: Int, _ point: MPPoint) {\n        if !inFootworkZone(local, point) { return }'),
        (engine, 'if (point != null && inFootworkZone(local, point)) { practicePaddlePlaced=true;movePaddle(local, point) }', ios_engine,
         'if let point, inFootworkZone(local, point) { practicePaddlePlaced = true; movePaddle(local, point) }'),
        (engine, 'private fun begin(seat: Int, point: Vec, height: Double, left: Boolean) {\n        strokes[seat].start(++serial, left, point, height)',
         ios_engine, 'private func begin(_ seat: Int, _ point: MPPoint, _ height: Double, left: Bool) {\n        serial += 1'),
        (engine, 'val s = strokes[seat]\n        if (s.contacted) return\n        s.contact(point, height)', ios_engine,
         'private func contact(_ seat: Int, _ point: MPPoint, _ height: Double) {\n        if strokes[seat].contacted { return }'),
        (engine, 'setTapPending=teams!=null && !receivingSet && !referee.mayServe(local)\n            if(setTapPending)teamHoldUntil=ticks+40', ios_engine,
         'setTapPending = teams != nil && !receivingSet && !referee.mayServe(local)\n            if setTapPending { teamHoldUntil = ticks + 40 }'),
        (engine, 'tappedAim = null; aimDp = 0.0; gestureSpeed = 0.0;', ios_engine, 'tappedAim = nil; aimDp = 0; gestureSpeed = 0;'),
        (engine, 'if(!tapTargets && control==CrossControl.BEGINNER && down)tappedAim=otherCourt(local,point)', ios_engine,
         'if !tapTargets && control == .beginner && down { tappedAim = otherCourt(local, point) }'),
        (engine, 'if(abs(dragDp.x)>12)tappedAim=null', ios_engine, 'if abs(drag.x) > 12 { tappedAim = nil }'),
        (engine, 'if(setTapPending && dragDp.length>12){setTapPending=false;teamHoldUntil=0L}', ios_engine,
         'if setTapPending && drag.length > 12 { setTapPending = false; teamHoldUntil = 0 }'),
        (engine, 'geometry.owner(point)==teammate(local) && teamFlight?.friendlyHits==0){teamPass=true;teamHoldUntil=0L;setTapPending=false}', ios_engine,
         'geometry.owner(point) == teammate(local), teamFlight?.friendlyHits == 0 {\n            teamPass = true; teamHoldUntil = 0; setTapPending = false'),
        (engine, 'if(setTapPending && !cancelled && !teamLift)teamHoldUntil=ticks+40\n        if(cancelled)teamHoldUntil=0L\n        setTapPending=false', ios_engine,
         'if setTapPending && !cancelled && !teamLift { teamHoldUntil = ticks + 40 }\n        if cancelled { teamHoldUntil = 0 }\n        setTapPending = false'),
        (engine, 'if (cancelled) { pendingTap = null; tappedAim=null }', ios_engine, 'if cancelled { pendingTap = nil; tappedAim = nil }'),
        (engine, 'if(playable() && inFootworkZone(local,point))movePaddle(local,point)', ios_engine,
         'if playable() && inFootworkZone(local, point) { movePaddle(local, point) }'),
        (engine, 'if(!playable() || control !in listOf(CrossControl.STARTER,CrossControl.STANDARD) || predictedReceiver!=local || receivingSet)return false',
         ios_engine, 'if !playable() || (control != .starter && control != .standard) || predictedReceiver != local || receivingSet { return false }'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (engine, 'if(!canAimReturn())return false\n            tappedAim=otherCourt(local,target)\n            aimDp=0.0;gestureSpeed=0.0\n            tap(local,restingPaddle)',
         ios_engine, 'if !canAimReturn() { return false }\n            tappedAim = otherCourt(local, target)\n            aimDp = 0; gestureSpeed = 0\n            tap(local, restingPaddle)'),
        (engine, 'if(drag.isFinite()){aimDp=drag;if(abs(drag)>12)tappedAim=null}', ios_engine, 'if drag.isFinite { aimDp = drag; if abs(drag) > 12 { tappedAim = nil } }'),
        (engine, 'p.length.isFinite() && geometry.owner(p)?.let { it!=local && teams?.same(it,local)!=true }==true', ios_engine,
         'guard let p = point, p.length.isFinite, let owner = geometry.owner(p), owner != local, teams?.same(owner, local) != true else { return nil }'),
        (engine, 'selectedAim ?: (if(abs(aimDp)<=12)otherCourt(local,tap)else null) ?: aim.point', ios_engine, 'second: selectedAim ?? tapped ?? aim.point'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (engine, 'pendingTap = null; tappedAim=null; aimDp = 0.0; gestureSpeed = 0.0; gestureAnchor = null;practicePaddlePlaced=false', ios_engine,
         'pendingTap = nil; tappedAim = nil; aimDp = 0; gestureSpeed = 0; gestureAnchor = nil; practicePaddlePlaced = false'),
        (engine, 'geometry.fromLocal(mate,0.0,if(teamLift)CrossShots.SET_DEPTH else .88),teamLift)', ios_engine,
         'geometry.fromLocal(mate, 0, teamLift ? CrossShots.setDepth : 0.88), lob: teamLift)'),
        (engine, 'if(shouldSet)CrossShots.SET_DEPTH else .88', ios_engine, 'shouldSet ? CrossShots.setDepth : 0.88'),
        (engine, 'variation = if(automaticContact)sway() else 0.0)', ios_engine, 'variation: automaticContact ? sway() : 0)'),
        (engine, 'val selected=(selectedAim ?: tappedAim)?.takeUnless', ios_engine, 'var selected = selectedAim ?? tappedAim'),
        (engine, 'return (selectedAim ?: tappedAim)?.let(geometry::owner) ?: aims.aim(local, aimDrag(), 0.0, sender = referee.striker).opponent', ios_engine,
         'if let owner = (selectedAim ?? tappedAim).flatMap({ geometry.owner($0) }) { return owner }'),
        (engine, 'teamLift=true;teamPass=true;teamHoldUntil=0L;setTapPending=false;pendingTap=null', ios_engine,
         'teamLift = true; teamPass = true; teamHoldUntil = 0; setTapPending = false; pendingTap = nil'),
        (engine, 'practicePaddlePlaced=true\n        return true', ios_engine, 'practicePaddlePlaced = true\n        return true'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (engine, 'teamLift=false;teamPass=false;teamHoldUntil=0L;setTapPending=false', ios_engine, 'teamLift = false; teamPass = false; teamHoldUntil = 0; setTapPending = false'),
        (engine, 'val ballVisible get()=referee.phase!=RallyPhase.AWAITING_SERVE || strokes[referee.server].active', ios_engine,
         'var ballVisible: Bool { referee.phase != .awaitingServe || strokes[referee.server].active }'),
        (engine, 'val velocity=if(s.stopped)previous?.velocity ?: s.velocity else s.velocity', ios_engine,
         'let velocity = s.stopped ? (previous?.velocity ?? s.velocity) : s.velocity'),
        (engine, 'val net=netAge<.02', ios_engine, 'let net = netAge < 0.02'),
        (engine, 'if(net)velocity*(-.2)else velocity,if(s.stopped)previous?.lift ?: s.lift else s.lift,\n            floor=-.38,onTable=geometry::onTable,classicNet=false)',
         ios_engine, 'net ? velocity * -0.2 : velocity, s.stopped ? (previous?.lift ?? s.lift) : s.lift,\n                                floor: -0.38, onTable: { table.onTable($0) }, classicNet: false)'),
        (engine, 'private fun coast() { coastBall();looseBall?.advance(STEP,physics,emptyList()) }', ios_engine,
         'private func coast() { coastBall(); looseBall?.advance(CrossEngine.step, physics) }'),
        (engine, 'private fun stepBall() {\n        beforeBallStep=ball.state', ios_engine, 'private func stepBall() {\n        beforeBallStep = ball.state'),
        (engine, 'private fun resolved(outcome: RallyOutcome) {\n        coastBall()', ios_engine, 'private func resolved(_ outcome: CrossRallyOutcome) {\n        coastBall()'),
        (engine, 'looseBall=null;beforeBallStep=null', ios_engine, 'looseBall = nil; beforeBallStep = nil'),
        (engine, 'beforeBallStep=ball.state\n        ball.restore(state.ball)\n        if(next.phase==RallyPhase.RESOLVED){\n            if(next.rallyId!=old.rallyId)looseBall=null\n            coastBall()\n        }else looseBall=null',
         ios_engine, 'beforeBallStep = ball.state\n        ball.restore(state.ball)'),
        (engine, 'if(next.rallyId!=old.rallyId)looseBall=null', ios_engine,
         'if next.phase == .resolved {\n            if next.rallyId != old.rallyId { looseBall = nil }\n            coastBall()\n        } else { looseBall = nil }'),
        (engine, 'reconciliation = before - (looseBall?.position ?: ball.position)', ios_engine, 'reconciliation = before - (looseBall?.position ?? ball.position)'),
        (engine, 'val renderBallPosition get() = (looseBall?.position ?: ball.position) + reconciliation * (reconciliationAge / BLEND)', ios_engine,
         'var renderBallPosition: MPPoint { (looseBall?.position ?? ball.position) + reconciliation * (reconciliationAge / CrossEngine.blend) }'),
        (shots, 'const val SET_DEPTH = .88', ios_shots, 'static let setDepth = 0.88'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (pose, 'if(!stroke.active || !stroke.contacted)return rest to 0.0', ios_pose, 'if !stroke.active || !stroke.contacted { return (rest, 0) }'),
        (pose, 'val holdEnd=minOf(stroke.impactAt+.07,stroke.total)', ios_pose, 'let holdEnd = min(stroke.impactAt + 0.07, stroke.total)'),
        (pose, 'val t=((stroke.age-holdEnd)/(stroke.total-holdEnd).coerceAtLeast(.001)).coerceIn(0.0,1.0)', ios_pose,
         'let t = ((stroke.age - holdEnd) / max(0.001, stroke.total - holdEnd)).mpClamp(0, 1)'),
        (pose, 'val eased=t*t*(3-2*t)\n        return (stroke.point*(1-eased)+rest*eased) to stroke.height*(1-eased)', ios_pose,
         'let eased = t * t * (3 - 2 * t)\n        return (stroke.point * (1 - eased) + rest * eased, stroke.height * (1 - eased))'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (practice, 'if(stage.aimed && nextIn<=0 && engine.selectedAim==null &&\n      engine.referee.phase==RallyPhase.AWAITING_SERVE)return', ios_practice,
         'if stage.aimed && nextIn <= 0 && engine.selectedAim == nil && engine.referee.phase == .awaitingServe { return }'),
        # The cross court: the post-point draw order and ball (5375378), paddle recovery (d0bed3b), the Standard gesture (fcfd6b2,
        # d0bed3b), the learners' drag (c93e760, 6fcb446, 971e958) and the double tap (971e958).
        (court, 'if(engine.postPointBall){\n            drawNets(canvas)\n            val ballDepth=g.toView(viewSeat,engine.renderBallPosition).y', ios_scene,
         'netsNode.zPosition = 1.9\n            func depthOf(_ seat: Int) -> Double { g.toView(viewSeat, g.home(seat)).y }\n            let ball = g.toView(viewSeat, engine.renderBallPosition).y'),
        (court, 'if(!drawn && ballDepth<g.toView(viewSeat,g.home(seat)).y){', ios_scene, 'if drawn == nil && ball < depthOf(seat) { drawn = depth - 0.05 }'),
        (court, 'if(engine.postPointBall)return PointF()', ios_scene, 'if engine.postPointBall { return .zero }'),
        (court, 'fun renderedBallPoint():PointF=screen(engine.renderBallPosition,engine.renderHeight)', ios_scene,
         'let b = screen(engine.renderBallPosition, engine.renderHeight), o = ballOffset()'),
        (court, 'if(!engine.ballVisible)return\n        val ground = engine.renderBallPosition\n        val h = engine.renderHeight\n        if(h<0 && g.onTable(ground))return',
         ios_scene, 'let ground = engine.renderBallPosition\n        let h = engine.renderHeight\n        guard engine.ballVisible, !(h < 0 && g.onTable(ground)) else {'),
        (court, 'val radius = size * BALL * (1 + h.coerceIn(0.0, .4).toFloat() * .35f)', ios_scene, 'let radius = unit * CrossScene.ballSize * (1 + h.mpClamp(0, 0.4) * 0.35)'),
        (court, 'val lifted = (h.coerceIn(0.0,1.5) / 1.5).toFloat()\n        if (h>=0 && engine.geometry.onTable(ground)) {', ios_scene,
         'let raised = h.mpClamp(0, 1.5) / 1.5\n        if h >= 0 && g.onTable(ground) {'),
        (court, 'private fun lift(h: Double) = if(h<0)h*LIFT_MAX/LIFT_SCALE else LIFT_MAX * (1 - exp(-h / LIFT_SCALE))', ios_scene,
         'h < 0 ? h * CrossScene.liftMax / CrossScene.liftScale : CrossScene.liftMax * (1 - exp(-h / CrossScene.liftScale))'),
        (court, 'val pose = CrossPaddlePose.at(stroke,at)\n        val p = pose.first\n        val q = screen(p,pose.second)', ios_scene,
         'let pose = CrossPaddlePose.at(stroke, at)\n        let p = pose.point\n        paddleNode.isHidden = false\n        paddleNode.position = sk(unpanned(p, pose.height))'),
        # v36 (Android 0b03418 / e7fb968) replaced the drawn footwork clamp; check_court_v36 compares the new one with Android 91541e1.
        (court, 'standardGesture=engine.control in listOf(CrossControl.STARTER,CrossControl.STANDARD) &&\n                engine.localSeat?.let{!engine.referee.mayServe(it)}==true && !engine.receivingSet && !engine.tapTargets',
         ios_scene, 'standardGesture = (engine.control == .starter || engine.control == .standard) && !serving && !engine.receivingSet && !engine.tapTargets'),
        (court, 'val startsOnBall=hypot(event.x-visibleBall.x,event.y-visibleBall.y)<max(44*density,scale*.16f)', ios_scene,
         'let startsOnBall = hypot(Double(p.x - visibleBall.x), Double(p.y - visibleBall.y)) < max(44, scale * 0.16)'),
        # v36 (Android 0b03418) replaced the learners' drag rule; check_court_v36 compares the new one with Android 91541e1.
        (court, 'standardWidth=abs(screen(g.fromView(viewSeat,Vec(v.x+1,v.y))).x-screen(standardAnchor).x).coerceAtLeast(1f)', ios_scene,
         'standardWidth = max(1, abs(Double(screen(g.fromView(viewSeat, MPPoint(anchor.x + 1, anchor.y))).x - screen(standardAnchor).x)))'),
        (court, 'raisedTap=event.eventTime-lastTapAt in 1..android.view.ViewConfiguration.getDoubleTapTimeout().toLong() && hypot(event.x-lastTapX,event.y-lastTapY)<56*density && engine.liftToTeammate()',
         ios_scene, 'raisedTap = gap >= 0.001 && gap <= CrossScene.doubleTapTimeout && hypot(p.x - lastTapPoint.x, p.y - lastTapPoint.y) < 56 && engine.liftToTeammate()'),
        (court, 'if(raisedTap)return // the second tap armed a set', ios_scene, 'if raisedTap { return }\n        if standardGesture { standardTouch(p, down: down, up: up); return }'),
        (court, 'visibleDistance<max(44*density,scale*.16f) && visibleDistance<hypot(x-groundBall.x,y-groundBall.y)', ios_scene,
         'visibleDistance < max(44, scale * 0.16) && visibleDistance < hypot(Double(p.x - groundBall.x), Double(p.y - groundBall.y))'),
        (court, 'world(groundBall.x+x-rawBall.x-offset.x,groundBall.y+y-rawBall.y-offset.y)', ios_scene,
         'world(Double(groundBall.x + p.x - rawBall.x - offset.x), Double(groundBall.y + p.y - rawBall.y - offset.y))'),
        # v36 (Android 0a88c47 FootworkDrag) replaced the learners' drag mapping; check_court_v36 compares the new one with Android 91541e1.
        (court, 'p.u.coerceIn(-CrossGeometry.STRIKE_HALF,engine.localFootworkRight),\n                p.v.coerceIn(CrossGeometry.STRIKE_NEAR,CrossGeometry.STRIKE_FAR))else projected',
         ios_scene, 'at.u.mpClamp(-CrossGeometry.strikeHalf, engine.localFootworkRight),\n                                                                    at.v.mpClamp(CrossGeometry.strikeNear, CrossGeometry.strikeFar)) : projected'),
        (court, 'if(practiceDrag && engine.receivingSet){engine.moveOnly(point);return}', ios_scene, 'if practiceDrag && engine.receivingSet { engine.moveOnly(point); return }'),
        (court, 'standardDragged=standardDragged || hypot(x-downX,y-downY)>12*density', ios_scene,
         'standardDragged = standardDragged || hypot(p.x - downPoint.x, p.y - downPoint.y) > 12'),
        (court, 'val speed=hypot((tracker?.getXVelocity(pointerId)?:0f).toDouble(),(tracker?.getYVelocity(pointerId)?:0f).toDouble())/standardWidth', ios_scene,
         'let speed = hypot(Double(finger.dx), Double(finger.dy)) / standardWidth'),
        # v36 (Android 0a88c47 FootworkDrag) replaced the Standard footwork mapping; check_court_v36 compares the new one with Android 91541e1.
        (court, 'engine.aimReturn(0.0,0.0,true,world(x,y))', ios_scene, 'engine.aimReturn(drag: 0, speed: 0, start: true, target: world(Double(p.x), Double(p.y)))'),
        # The loose ball (5375378, ab089c5).
        (loose, 'val floor:Double=-.85, private val onTable:(Vec)->Boolean={it.inside}, private val classicNet:Boolean=true, private val farEnd:Double?=null',
         ios_loose, 'floor: Double = -0.85,\n         onTable: @escaping (MPPoint) -> Bool = { $0.inside }, classicNet: Bool = true, farEnd: Double? = nil'),
        (loose, 'var left=delta.coerceIn(0.0,.1)\n  while(left>1e-9){val dt=min(left,1.0/240);left-=dt;step(dt,t,bodies)}', ios_loose,
         'var left = delta.mpClamp(0, 0.1)\n        while left > 1e-9 { let dt = min(left, 1.0 / 240); left -= dt; step(dt, t, bodies) }'),
        (loose, 'if(farEnd!=null && farCoastRemaining==null && position.y<=farEnd && velocity.y<0){\n   farCoastRemaining=.4', ios_loose,
         'if let farEnd, farCoastRemaining == nil, position.y <= farEnd, velocity.y < 0 {\n            farCoastRemaining = 0.4'),
        (loose, 'if(speed>.9)velocity=Vec(velocity.x*.9/speed,velocity.y*.9/speed)', ios_loose,
         'if speed > 0.9 { velocity = MPPoint(velocity.x * 0.9 / speed, velocity.y * 0.9 / speed) }'),
        (loose, 'val travel=if(remaining==null)dt else if(remaining<=0)0.0 else min(dt,remaining).let{it*(1-.5*it/remaining)}', ios_loose,
         'if remaining <= 0 { travel = 0 } else { let part = min(dt, remaining); travel = part * (1 - 0.5 * part / remaining) }'),
        (loose, 'val factor=if(remaining<=0)0.0 else (1-dt/remaining).coerceAtLeast(0.0)', ios_loose, 'let factor = remaining <= 0 ? 0 : max(0, 1 - dt / remaining)'),
        (loose, 'farCoastRemaining=(remaining-dt).coerceAtLeast(0.0)\n   position=position.copy(y=max(position.y,farEnd!!-.20))', ios_loose,
         'farCoastRemaining = max(0, remaining - dt)\n            position = MPPoint(position.x, max(position.y, farEnd - 0.20))'),
        (loose, 'height+=lift*dt-.5*t.gravity*dt*dt;lift-=t.gravity*dt', ios_loose, 'height += lift * dt - 0.5 * t.gravity * dt * dt; lift -= t.gravity * dt'),
        (loose, 'if(length<1e-8){nx=0.0;ny=if(before.y<b.y)-1.0 else 1.0}else{nx/=length;ny/=length}', ios_loose,
         'if length < 1e-8 { nx = 0; ny = before.y < b.y ? -1 : 1 } else { nx /= length; ny /= length }'),
        (loose, 'velocity=Vec(velocity.x-1.50*inward*nx,velocity.y-1.50*inward*ny)', ios_loose,
         'velocity = MPPoint(velocity.x - 1.50 * inward * nx, velocity.y - 1.50 * inward * ny)'),
        (loose, 'val radial=sqrt(dx*dx+dy*dy).coerceAtLeast(.001)\n    position=Vec(b.x+(position.x-b.x)/radial*1.002,b.y+(position.y-b.y)/radial*1.002)\n    bodyHits++;lastBody=b;bodyCooldown=.08',
         ios_loose, 'let radial = max(sqrt(dx * dx + dy * dy), 0.001)\n                position = MPPoint(b.x + (position.x - b.x) / radial * 1.002, b.y + (position.y - b.y) / radial * 1.002)\n                bodyHits += 1; lastBody = b; bodyCooldown = 0.08'),
        (loose, 'position=Vec(position.x,.5+if(before.y<.5)-.001 else .001)\n   velocity=Vec(velocity.x*.7,-velocity.y*.2)', ios_loose,
         'position = MPPoint(position.x, 0.5 + (before.y < 0.5 ? -0.001 : 0.001))\n            velocity = MPPoint(velocity.x * 0.7, -velocity.y * 0.2)'),
        (loose, "if(!onTable(before) && onTable(position) && height in -.045..0.0){\n   velocity=if(before.y !in 0.0..1.0)velocity.copy(y=-velocity.y*.4) else velocity.copy(x=-velocity.x*.4)",
         ios_loose, 'if !onTable(before) && onTable(position) && height >= -0.045 && height <= 0 {\n            velocity = !(before.y >= 0 && before.y <= 1) ? MPPoint(velocity.x, -velocity.y * 0.4) : MPPoint(-velocity.x * 0.4, velocity.y)'),
        (loose, 'val table=onTable(position) && z>=-1e-6', ios_loose, 'let table = onTable(position) && z >= -1e-6'),
        (loose, 'lift=if(impact<.16)0.0 else impact*if(table)t.bounceRestitution else .42\n   velocity=Vec(velocity.x*.82,velocity.y*.82)', ios_loose,
         'lift = impact < 0.16 ? 0 : impact * (table ? t.bounceRestitution : 0.42)\n            velocity = MPPoint(velocity.x * 0.82, velocity.y * 0.82)'),
        (loose, 'val rolling=abs(height-ground)<.002 && abs(lift)<.16\n  val drag=exp(-dt*if(rolling)5.0 else .18)', ios_loose,
         'let rolling = abs(height - ground) < 0.002 && abs(lift) < 0.16\n        let drag = exp(-dt * (rolling ? 5.0 : 0.18))'),
        (loose, 'if(rolling && hypot(velocity.x,velocity.y)<.025){velocity=Vec(0.0,0.0);lift=0.0;settled=true}', ios_loose,
         'if rolling && hypot(velocity.x, velocity.y) < 0.025 { velocity = .zero; lift = 0; settled = true }'),
        # The classic engine and court (5375378, af84f72, ab089c5, fcfd6b2).
        (modern, 'if(lastResolution?.fault==Fault.NET)Vec(f.velocity.x*.7,-f.velocity.y*.2)else f.velocity,\n            f.verticalVelocity,floor=-2.03,farEnd=0.0)}',
         ios_classic, 'lastResolution?.fault == .net ? MPPoint(f.velocity.x * 0.7, -f.velocity.y * 0.2) : f.velocity\n        looseBall = MPLooseBall(f.position, f.height, velocity, f.lift, floor: -2.03, farEnd: 0)'),
        (modern, 'val ballVisible get()=flight!=null || looseBall!=null', ios_classic, 'var ballVisible: Bool { flight != nil || looseBall != nil }'),
        (modern, 'val renderHeight get()=looseBall?.height ?: flight?.height ?: .055', ios_classic, 'var renderHeight: Double { looseBall?.height ?? flight?.height ?? 0.055 }'),
        (modern, 'looseBall?.advance(delta,tuning,emptyList())', ios_classic, 'looseBall?.advance(delta, tuning)'),
        (modern, 'val tapPrepared=control==Control.TAP && pendingTap!=null && !childStroke.contacted && childStroke.age>=.04 && childStroke.age<=childStroke.total',
         ios_classic, 'let tapPrepared = !level.pro && pendingTap != nil && !childStroke.contacted && childStroke.age >= 0.04 && childStroke.age <= childStroke.total'),
        (modern, 'if (!automaticContact && (tapPrepared || control==Control.SWIPE && childStroke.contactWindow) && childReturnOpen) {', ios_classic,
         'if !automaticContact && (tapPrepared || level.pro && childStroke.contactWindow) && childReturnOpen {'),
        (modern, 'if (childStroke.age > childStroke.total && !childStroke.contacted && pendingTap != null) { pendingTap = null; status = GameStatus.MISSED }',
         ios_classic, 'if childStroke.age > childStroke.total && !childStroke.contacted && pendingTap != nil { pendingTap = nil; status = "MISSED" }'),
        (modern, 'lastResolution = result; childReturnOpen = false; awaitingServe = false\n        coastBall()', ios_classic,
         'lastResolution = result; childReturnOpen = false; awaitingServe = false\n        coastBall()'),
        (modern, 'if (!awaitingServe && point.y<.5) return', ios_classic, 'if !awaitingServe && point.y < 0.5 { return }'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (modern, 'val target=Vec(point.x,point.y.coerceIn(.78,.96))', ios_classic, 'let target = MPPoint(point.x, point.y.mpClamp(0.78, 0.96))'),
        (modern, 'if(cancelled)pendingTap=null', ios_classic, 'if cancelled { pendingTap = nil }'),
        (modern, 'if(!playable() || awaitingServe || pendingServe!=null || !point.strikeZone)return\n        restingPaddle=point;restingPaddleHeight=0.0;paddle=point',
         ios_classic, 'if !playable || awaitingServe || pendingServe != nil || !point.strikeZone { return }\n        restingPaddle = point; restingHeight = 0; paddle = point'),
        # v36 (Android 0b03418 / aefb7b4) replaced this rule; check_v36_game compares the new one with Android 0a88c47.
        (modern, 'if(start){if(!canAimReturn())return false;touch(restingPaddle)}', ios_classic, 'if start { if !canAimReturn() { return false }; touch(restingPaddle) }'),
        (modern, 'if(displacement.isFinite())tapAim=(displacement/.085).coerceIn(-2.0,2.0)', ios_classic,
         'if displacement.isFinite { tapAim = (displacement / 0.085).mpClamp(-2, 2) }'),
        (modern, 'val before=renderBallPosition', ios_classic, 'let before = renderedBall'),
        (modern, 'if(s.pointDelay!=null || s.score.winner!=null){if(!sameFinishedPoint)looseBall=null;coastBall()}else looseBall=null', ios_classic,
         'if s.pointDelay != nil || s.score.winner != nil { if !sameFinishedPoint { looseBall = nil }; coastBall() } else { looseBall = nil }'),
        (modern, 'val displayed=looseBall?.position ?: ballPosition', ios_classic, 'let displayed = looseBall?.position ?? ball'),
        (modern, 'looseBall=null;flight=Flight.restore(s)', ios_classic, 'looseBall = nil; flight = f'),
        (modern_court, 'val behindFar=engine.postPointBall && ball.y<-.10\n        val behindNear=ball.y<1.12', ios_classic_scene,
         'let behindFar = engine.postPointBall && p.y < -0.10, behindNear = p.y < 1.12\n        ballNode.zPosition = behindFar ? 3.1 : behindNear ? 3.4 : 5'),
        (modern_court, 'if(!engine.ballVisible || (engine.renderHeight<0 && ball.inside))return', ios_classic_scene,
         'ballNode.isHidden = !engine.ballVisible || (drawnHeight < 0 && p.inside)'),
        (modern_court, 'if(engine.ballVisible && engine.renderHeight>=0 && ball.inside){', ios_classic_scene,
         'shadowNode.isHidden = !(engine.ballVisible && drawnHeight >= 0 && p.inside)'),
        (modern_court, 'standardGesture=engine.control==Control.TAP && !engine.automaticContact && !engine.awaitingServe', ios_classic_scene,
         'standardGesture = !engine.level.pro && !engine.automaticContact && !engine.awaitingServe'),
        (modern_court, 'standardDragged=standardDragged || hypot(x-standardDownX,y-standardDownY)>12*resources.displayMetrics.density', ios_classic_scene,
         'standardDragged = standardDragged || hypot(location.x - standardDown.x, location.y - standardDown.y) > 12'),
        (modern_court, 'val displacement=(x-standardAimX)/table.width().toDouble()', ios_classic_scene,
         'let displacement = Double(location.x - standardAimX) / max(1, tableWidth)'),
        # v36 (Android 0a88c47 FootworkDrag) replaced the classic footwork mapping; check_court_v36 compares the new one with Android 91541e1.
        (modern_court, '}else if(event.actionMasked==MotionEvent.ACTION_UP)engine.aimReturn(0.0,Vec(0.0,0.0),true)', ios_classic_scene,
         '} else if up { engine.aimReturn(0, movement: .zero, start: true) }'),
        (modern_court, 'table.set(x + 93 * horizontalScale, y + 186 * scale, x + 847 * horizontalScale, y + 1437 * scale)', ios_classic_scene,
         # v36 strip step (Android 5d4719b `place(x, y, vertical, horizontalScale)`): the table's length uses the arena's own scale.
         'let tableWidth = MPProjection.tableWidth * horizontalScale, tableHeight = (MPProjection.bottom - MPProjection.top) * verticalScale'),
        (modern_court, 'return arena.top + ((ground-height*(CourtProjection.TABLE_BOTTOM-CourtProjection.TABLE_TOP)*.075)/1672*arena.height()).toFloat()',
         ios_classic_scene, 'let y = ground - height * (MPProjection.bottom - MPProjection.top) * 0.075'),
    ]
    for kotlin_source, kotlin, swift_source, swift in rules:
        check(kotlin in kotlin_source, f'Android changed: {kotlin[:70]}')
        check(swift in swift_source, f'iOS lacks the Android rule: {swift[:70]}')
    # The superseded behaviour is gone.
    for old, source, label in [('if seat == localSeat { rest(seat, point) }', ios_engine, 'a swing or contact still moves the stance'),
                               ('teamHoldUntil = ticks + 34', ios_engine, 'the 34-substep team hold'),
                               ('gap <= 0.280', ios_scene, 'the fixed 280 ms double tap'),
                               ('private func coast() { if !ball.stopped { ball.step(CrossEngine.step) } }', ios_engine, 'the ball still steps after a point'),
                               ('min(2.55, CrossShots.flightTime', ios_engine, 'the old raised pass'),
                               ('guard awaitingServe || point.strikeZone else { return }', ios_classic, 'the classic strike-zone tap gate'),
                               ('childStroke.age > childStroke.windowEnd', ios_classic, 'the classic tap expiring at the window end')]:
        check(old not in source, f'MultiPong/ still has {label}')
    check(engine.count('localFootworkRight') == 2 and 'fun aimReturn(drag:Double, speed:Double, start:Boolean, target:Vec?=null):Boolean' in engine,
          'Android aimReturn/localFootworkRight changed')
    return len(rules)


# ---- Stage 4 (2026-11-09): rooms, checked against Android STAGE1_COMMIT --------------------------------------------------------
# Rematches and the Loading page (5375378, 3f13c40), saved friendly and team lineups and clockwise seats (1fc4bc2), Back's Save
# and exit / Exit without saving / Stay with explicit saves and the Firebase lobby rollback (452d82c, 83b050d, 9adf1f1),
# two-player tournaments (bb8acda), and the Firebase rules (1fc4bc2: the friendly host may create and start a house-only final).

STAGE4_RULES = [
    ('firebase-setup/merged-database-rules.json', 'Tests/MultiPongFirebase/rules/merged.json'),
    ('firebase/crosspong.rules.fragment.json', 'Tests/MultiPongFirebase/rules/crosspong.fragment.json'),
]


def check_stage4(android, sources):
    """Rooms (5375378, 3f13c40, 1fc4bc2, 452d82c, 83b050d, 9adf1f1, bb8acda) against Android."""
    compared = 0
    # The Firebase rules mirror is Android's rules byte for byte (line endings aside), with the house-player final rule.
    for rel, ios in STAGE4_RULES:
        mine = (ROOT / ios).read_bytes().replace(b'\r\n', b'\n')
        check(mine == android_bytes(android, rel).replace(b'\r\n', b'\n'), f'{ios} differs from Android {rel} at {STAGE1_COMMIT[:7]}')
        compared += 1
    fragment = (ROOT / 'Tests/MultiPongFirebase/rules/crosspong.fragment.json').read_text(encoding='utf-8')
    # generate-rules.cjs: friendly ? all(allBots, `$match.endsWith('_D')`, `${v(S,'host')} == auth.uid`, `${phase} == 'WAITING'`)
    house_final = ("$match.endsWith('_D')) && (newData.parent().parent().child('host').val() == auth.uid) && "
                   "(newData.child('phase').val() == 'WAITING')")
    check(house_final in fragment and house_final in (ROOT / 'Tests/MultiPongFirebase/rules/merged.json').read_text(encoding='utf-8'),
          'the rules mirror lacks the friendly host\'s house-only final (1fc4bc2)')
    tests = (ROOT / 'Tests/MultiPongFirebase/tests/crosspong.test.cjs').read_text(encoding='utf-8').replace('\r\n', '\n')
    android_tests = android_blob(android, 'firebase/tests/crosspong.test.cjs')
    start = android_tests.find("test('multi21 rematch creates host room before restoring bot seats'")
    check(start > 0 and tests.endswith(android_tests[start:]), 'crosspong.test.cjs lacks Android\'s multi21 rules tests (1fc4bc2)')
    compared += 1
    # The catalog: "Loading…" right after "Opening…" (3f13c40) and the novemberSeven2026 group (452d82c), Android's texts.
    app_text = android_rows(android_blob(android, APP_TEXT))
    catalog = swift_rows(CATALOG.read_text(encoding='utf-8'))
    # Android 0e834a7 renamed "Opening…" to "The screen is loading…" in its place.
    for key, before in (('Loading…', 'The screen is loading…'),):
        expected = [r for r in app_text if r[1] == key]
        mine = [r for r in catalog if r[1] == key]
        check(len(expected) == 1 and [r[2] for r in mine] == [expected[0][2]], f'the catalog row {key!r} differs from Android')
        keys = [r[1] for r in catalog]
        check(key in keys and before in keys and keys.index(key) == keys.index(before) + 1, f'the catalog row {key!r} does not follow {before!r}')
        compared += 1
    expected_rows = [r for r in app_text if r[0] == 'novemberSeven2026']
    mine_rows = [r for r in catalog if r[0] == 'novemberSeven2026']
    check(len(expected_rows) == 4 and mine_rows == expected_rows, 'the catalog rows novemberSeven2026 differ from the Android AppText.kt')
    compared += len(expected_rows)
    # Android's texts (EN/HE) at the iOS call sites.
    play = android_blob(android, KT + 'multiplayer/PlayActivity.kt')
    match_activity = android_blob(android, KT + 'multiplayer/PrivateMatchActivity.kt')
    exit_dialog = play[play.index('private fun confirmRoomExit'):play.index('private fun saveRoomAndExit')]
    texts = set(kotlin_pairs(exit_dialog)) | set(kotlin_pairs(exit_dialog, r'\baction\('))
    check(len(texts) == 7, f'Android confirmRoomExit texts changed: {sorted(texts)}')
    for name in ('Play again', 'Loading…'):
        texts |= {p for p in kotlin_pairs(match_activity + play) if p[0] == name}
    texts |= {p for p in kotlin_pairs(play) if p[0] in ('You sit nearest the camera. The other seats go clockwise.', 'Two players use the classic table.')}
    check(len(texts) == 11, f'the stage-4 texts changed: {sorted(texts)}')
    for en, he in sorted(texts):
        check(has_pair(sources, en, he), f'MultiPong lacks the Android text {en[:50]!r}')
    compared += len(texts)
    journey = android_blob(android, KT + 'cross/CrossJourneyActivity.kt')
    models = android_blob(android, KT + 'multiplayer/PongModels.kt')
    repository = android_blob(android, KT + 'multiplayer/PongRepository.kt')
    book = android_blob(android, KT + 'multiplayer/RoomBook.kt')
    rematch = android_blob(android, KT + 'multiplayer/FriendlyRematch.kt')
    rollback = android_blob(android, KT + 'multiplayer/SavedLobbyRollback.kt')
    comparison = android_blob(android, KT + 'multiplayer/SaveComparison.kt')
    ios_models = read('MultiPong/MPMultiplayerModels.swift')
    ios_controller = read('MultiPong/MPController.swift')
    ios_view = read('MultiPong/ModernPongView.swift')
    ios_rooms = read('MultiPong/ModernPongRooms.swift')
    ios_preferences = read('MultiPong/MPPreferences.swift')
    ios_repository = read('MultiPong/MPRepository.swift')
    ios_journey = read('MultiPong/MPXJourney.swift')
    rules = [
        # 5375378 / 1fc4bc2: rematches.
        (rematch, 'fun available(s:Session,uid:String)=s.kind==SessionKind.FRIENDLY && s.complete &&', ios_models,
         's.kind == .friendly && s.complete && s.participants[uid] != nil && s.participants[uid]?.bot == nil &&'),
        (rematch, 's.participants.values.all{it.id==uid || it.bot!=null}', ios_models, 's.participants.values.allSatisfy { $0.id == uid || $0.bot != nil }'),
        (rematch, 'return s.copy(code=code,host=uid,matches=emptyMap(),connections=emptyMap(),state="WAITING",', ios_models,
         'next.code = code; next.host = uid; next.matches = [:]; next.connections = [:]; next.state = "WAITING"'),
        (rematch, 'createdAt=now,lastActivityAt=now,departed=emptySet(),rounds=emptyMap())', ios_models,
         'next.createdAt = now; next.lastActivityAt = now; next.departed = [:]; next.rounds = [:]'),
        (play, 'val hostOnly=fresh.copy(participants=fresh.participants.filterKeys{it==repo.uid},seats=fresh.seats.filterKeys{it==repo.uid})', ios_controller,
         'hostOnly.participants = fresh.participants.filter { $0.key == uid }'),
        (play, 'repo.mutate(created.kind,created.code,{it.copy(participants=fresh.participants,seats=fresh.seats)})', ios_controller,
         'next.participants = fresh.participants; next.seats = fresh.seats'),
        (match_activity, 'if(again)MatchResultDialog.Action(tr("Play again","לשחק שוב"),0xff83dfad.toInt()){closeResult(true)}', ios_view,
         'MPXResultCard.Action(title: t("Play again", "לשחק שוב"), color: 0xff83dfad, close: { model.closeResult(replay: true) })'),
        (match_activity, 'else MatchResultDialog.Action(action,0xffa6dcff.toInt()){closeResult()}', ios_view,
         'MPXResultCard.Action(title: close, color: 0xffa6dcff, close: { model.closeResult() })'),
        (match_activity, 'secondary=if(again)MatchResultDialog.Action(action){closeResult()}else null', ios_view,
         'secondary: again ? MPXResultCard.Action(title: close, close: { model.closeResult() }) : nil'),
        # 5375378: the Loading page (iOS 2026-11-10: not while this player's own Ready is still needed, check_ios_fixes).
        (play, 'if(s.kind==SessionKind.FRIENDLY && s.participants.values.any{it.bot!=null})showMatchLoading()', ios_controller,
         'if s.kind == .friendly && s.participants.values.contains(where: { $0.bot != nil }),'),
        (play, 'private fun detach(){launchingMatch=false;roomEpoch++;fullRosterSeenAt=0L;rosterStartPosted=false;', ios_controller,
         'loadingMatch = false; roomEpoch &+= 1; fullRosterSeenAt = 0; rosterStartPosted = false'),
        # 1fc4bc2: saved friendly lineups, the full-roster pause and clockwise seats.
        (play, 'if(s.kind!=SessionKind.FRIENDLY||s.host!=repository?.uid||s.participants.values.count{it.bot==null}!=1)return', ios_controller,
         'guard s.kind == .friendly, s.host == repo.uid, s.participants.values.filter({ $0.bot == nil }).count == 1'),
        (play, 'seats.entries.firstOrNull{it.value==(s.tableSize-n)%s.tableSize}?.key?.let{s.participants[it]?.bot?.characterId}}', ios_controller,
         'let seat = (s.tableSize - n) % s.tableSize'),
        (play, 'prefs.getString("friendlyRoster${s.tableSize}","").orEmpty().split(",").mapNotNull(BotRoster::find).distinctBy{it.id}.take(s.tableSize-1)', ios_controller,
         # v36 (Android 0b03418 friendlyHouseRoster): a saved house player who looks like someone at the table is swapped in place.
         'let players = MPRules.friendlyHouseRoster(s, saved: Array(saved.prefix(max(0, s.tableSize - 1))))'),
        (play, 'PongRules.addFriendlyHousePlayer(next,repo.uid,participant(c),(s.tableSize-i-1)%s.tableSize)', ios_controller,
         'seat: (size - i - 1) % size)'),
        (play, 'if(s.tableSize>=3 && (fullRosterSeenAt==0L || android.os.SystemClock.uptimeMillis()-fullRosterSeenAt<700L))return', ios_controller,
         'if s.tableSize >= 3 && (fullRosterSeenAt == 0 || MPController.uptime - fullRosterSeenAt < 700) { return }'),
        (play, 'if(s.participants.size<s.capacity)fullRosterSeenAt=0L', ios_controller, 'if s.participants.count < s.capacity { fullRosterSeenAt = 0 }'),
        (play, '},700L)', ios_controller, 'try? await Task.sleep(nanoseconds: 700_000_000)'),
        (play, 'reviewRestoredRoster=false;fullRosterSeenAt=android.os.SystemClock.uptimeMillis()-700L;maybeStart(s)', ios_controller,
         'fullRosterSeenAt = MPController.uptime - 700'),
        (play, 'val seat=(s.tableSize-displaySeat)%s.tableSize', ios_rooms, '(tableSize - shown) % tableSize'),
        (play, 'if(repo.uid in s.participants && repo.uid!=s.host)row.addView', ios_rooms, 'if s.participants[model.userID] != nil && model.userID != s.host {'),
        (play, 'change {PongRules.addFriendlyHousePlayer(it,repo.uid,chosen,it.freeSeats().maxOrNull())}', ios_controller, 'let free = seat ?? room.freeSeats().max()'),
        (journey, 'val candidates=(saved+BotRoster.all.map{it.id}).filter{it!=avatar}.distinct().take(3)', ios_journey,
         'for id in saved + MPRoster.all.map({ $0.id }) where id != avatar && !candidates.contains(id) { candidates.append(id) }'),
        (journey, 'prefs.edit().putString("teamRoster${if(twoOpponents)4 else 3}",ids.drop(1).joinToString(",")).apply()', ios_journey,
         'preferences.setTeamRoster((two ?? twoOpponents) ? 4 : 3, ids.dropFirst().joined(separator: ","))'),
        (journey, 'setOnCheckedChangeListener{_,v->rememberTeamRoster();twoOpponents=v;restoreTeamRoster();teams()}', ios_journey,
         'rememberTeamRoster(twoOpponents: oldValue); restoreTeamRoster()'),
        # 83b050d / 9adf1f1: Back, explicit saves and the rollback.
        (play, 'val changed=if(local!=null)local.hasUnsavedChanges(current) else previous==null||!SaveComparison.same(previous,current)||playedSinceRoomOpen', ios_controller,
         'else if let previous { changed = !MPSaveComparison.same(previous, s) || playedSinceRoomOpen }'),
        (play, 'if(previous!=null&&!changed)leaveRoomScreen()else confirmRoomExit(current)', ios_controller,
         'if previous != nil && !changed { leaveRoomScreen() } else { confirmRoomExit(s) }'),
        (play, 'if(useOnline&&!SavedLobbyRollback.available(previous,s,repository!!.uid))', ios_controller,
         'online && !MPSavedLobbyRollback.available(previous, s, uid: repo.uid) ? .keepsEarlierEntry : .discardsChanges'),
        (play, 'action("Save and exit","שמירה ויציאה",0xff83dfad.toInt(),"room-save-exit")', ios_view,
         # v36 (Android 84008a8 PongSpacing.DIALOG_BUTTON_DP): the question's actions are 56 pt high (`dialog: true`).
         'action(t("Save and exit", "שמירה ויציאה"), color: FamilyKit.color(0xff83dfad), dialog: true) { model.roomExitSave() }'),
        (play, 'action("Exit without saving","יציאה ללא שמירה",pink,"room-discard-exit")', ios_view,
         'action(t("Exit without saving", "יציאה ללא שמירה"), color: MPStyle.pink, dialog: true) { model.roomExitDiscard() }.foregroundStyle(.white)'),
        (play, 'action("Stay","להישאר",blue,"room-stay"){}', ios_view, 'action(t("Stay", "להישאר"), color: MPStyle.blue, dialog: true) { model.roomExitStay() }'),
        (play, 'if(!foreground||exiting||roomExitDialog?.isShowing==true||roomCode!=s.code)return', ios_controller,
         'guard foreground, !closing, !exiting, roomExitPrompt == nil, route == .lobby, session?.id == s.id else { return }'),
        (play, 'if(!delete){saveRoomAndExit(s);return}', ios_controller, 'func saveForLater() {\n        guard let s = session else { return }\n        saveRoomAndExit(s)'),
        (play, 'SavedLobbyRollback.available(previous,s,repo.uid)->repo.mutate(s.kind,s.code,', ios_controller,
         'restored = try await self.repo.mutate(s.kind, s.code) { try MPSavedLobbyRollback.restore(previous, edited: s, latest: $0, uid: uid) }'),
        (play, 'else->complete(Result.success(previous))', ios_controller, '} else { restored = previous }'),
        (play, 'val finished=room?.takeIf {it.complete&&!book.hasExplicitSave(SavedRoom(useOnline,it.kind,it.code))}', ios_controller,
         'let finished = session.flatMap { $0.complete && !preferences.hasExplicitSave($0) ? $0 : nil }'),
        (play, 'if(s.complete&&!book.hasExplicitSave(r)){book.dismissResult(r);local.remove(s);return@forEach}', ios_repository,
         'for s in sessions.values where s.complete && !keepCompleted(s) { remove(s) }'),
        (book, 'if(s.complete&&!hasExplicitSave(r)){store.edit().putBoolean("completed/${r.key}",true).apply();forget(r);return}', ios_preferences,
         'if s.complete && !hasExplicitSave(s) { flag("completed", s.id); removed(s); return }'),
        (book, '.putBoolean("completed/${r.key}",false).commit()) { "Could not save the game." }', ios_preferences, 'unflag("completed", s.id)'),
        (book, 'if(!r.online)local.saveCheckpoint(s)', ios_preferences, 'if let local { try? local.saveCheckpoint(room) }'),
        (repository, '"session" to PongCodec.session(s.copy(connections=emptyMap())),', ios_repository, 'room.connections = [:]'),
        (repository, 'copy(connections=emptyMap(),lastActivityAt=System.currentTimeMillis())', ios_repository,
         'restored.connections = [:]\n        restored.lastActivityAt = MPClock.now'),
        (repository, 'require(restored.kind==s.kind&&restored.code==s.code&&restored.host==uid)', ios_repository,
         'guard restored.kind == s.kind, restored.code == s.code, restored.host == uid else { throw MPError.permission }'),
        (repository, '((current?.matches?.keys?:emptySet())+s.matches.keys+restored.matches.keys).forEach {edit.remove("live/$it")}', ios_repository,
         'var ids = Set(s.matches.keys).union(restored.matches.keys)'),
        (comparison, 'private val housekeeping=setOf("connections","lastActivityAt","revision","serverAt","clientAt")', ios_models,
         'static let housekeeping: Set<String> = ["connections", "lastActivityAt", "revision", "serverAt", "clientAt"]'),
        (comparison, 'is Number->value.toDouble()', ios_models, 'return number.doubleValue'),
        (rollback, 'saved.state=="WAITING"&&current.state=="WAITING"&&saved.matches.isEmpty()&&current.matches.isEmpty()', ios_models,
         'saved.state == "WAITING" && current.state == "WAITING" && saved.matches.isEmpty && current.matches.isEmpty'),
        (rollback, 'require(latestBots==editedBots)', ios_models, 'guard latestBots == editedBots else { throw MPError.rollbackPeerEdit }'),
        (rollback, 'require(people.size<=latest.capacity)', ios_models, 'guard people.count <= latest.capacity else { throw MPError.rollbackFull }'),
        (rollback, 'if(latest.kind==SessionKind.TOURNAMENT)return restored', ios_models, 'if latest.kind == .tournament { return restored }'),
        (rollback, 'require(old !in seats.values)', ios_models, 'guard !seats.values.contains(old) else { throw MPError.rollbackSeat }'),
        # bb8acda: two-player tournaments stay pairs.
        (models, 'val table=if(!friendly&&capacity==2)2 else GroupTournament.tableSize(tableSize)', ios_models,
         'let table = !friendly && capacity == 2 ? 2 : MPGroupTournament.tableSize(tableSize)'),
        (play, 'if(twoPlayers&&table.selectedItemPosition!=0)table.setSelection(0,false)', ios_view, 'guard tournamentTwoPlayers, tournamentTable != 2 else { return }'),
        (play, 'robinHelp?.visibility=if(pairs())View.GONE else View.VISIBLE', ios_view, 'if table != 2 {'),
    ]
    for kotlin_source, kotlin, swift_source, swift in rules:
        check(kotlin in kotlin_source, f'Android changed: {kotlin[:70]}')
        check(swift in swift_source, f'iOS lacks the Android rule: {swift[:70]}')
    # The superseded behaviour is gone: Back no longer keeps a tournament silently, the old tournament question is gone.
    for old, source, label in [('tournamentExitPrompt', ios_controller + ios_view, 'the old "Save this tournament?" question'),
                               ('room.freeSeats().first', ios_controller, 'Add house player on the lowest free seat'),
                               ('primary: .init(title: close, color: MPXResultCard.pink)', ios_view, 'the pink-only result action')]:
        check(old not in source, f'MultiPong/ still has {label}')
    return compared + len(rules)


# ---- Stage 5 (2026-11-10): guidance and polish, checked against Android STAGE1_COMMIT (dd94c09) --------------------------

def ios_only_rows(text):
    """[(key, [es, ar, hi, nl])] of MultiPong/MPTextIOS.swift (rows may wrap over several lines)."""
    rows, i = [], 0
    while True:
        i = text.find('\n        ("', i)
        if i < 0:
            return rows
        key, i = parse_swift_string(text, i + 10)
        m = re.compile(r',\s*\[\s*').match(text, i)
        if not m:
            raise ValueError('unexpected MPTextIOS row near ' + key[:40])
        i, values = m.end(), []
        while True:
            value, i = parse_swift_string(text, i)
            values.append(value)
            m = re.compile(r',\s*').match(text, i)
            if m and text[m.end()] == '"':
                i = m.end()
                continue
            break
        m = re.compile(r'\s*\]\)').match(text, i)
        if not m:
            raise ValueError('unexpected MPTextIOS row end near ' + key[:40])
        i = m.end()
        rows.append((key, values))


def kotlin_template(text, start):
    """The raw Kotlin string (templates kept) that starts with `start`, as written between its quotes."""
    i = text.index('"' + start) + 1
    j = i
    while text[j] != '"' or text[j - 1] == BACKSLASH:
        j += 1
    return text[i:j]


def check_stage5(android, sources):
    """Guidance and polish (c93e760, 971e958, d0bed3b, a6c0b9a, d376d64, 80fc74e, 5375378, 63466d8, a7b47a4, e7f3f27, b58f0d5,
    651245f, 6fcb446, 1fc4bc2, dd94c09) against Android."""
    compared = 0
    app_text = android_rows(android_blob(android, APP_TEXT))
    catalog = swift_rows(CATALOG.read_text(encoding='utf-8'))
    # The catalog groups of this stage, and the rows it changed or added inside older groups.
    for group, count in (('dailyGuide2026', 17), ('courtTap2026', 4)):
        expected = [r for r in app_text if r[0] == group]
        mine = [r for r in catalog if r[0] == group]
        check(len(expected) == count and mine == expected, f'the catalog rows {group} differ from the Android AppText.kt')
        compared += len(expected)
    for key in ('Tap the golden court to serve there. The ball must bounce on your court first, then on the highlighted side.',
                'Swipe up through the bounced ball to smash', 'Your teammate is setting for you. Wait for the bounce.'):
        if key in FEEDBACK_PERIOD_KEYS:
            # Android 0e834a7 ended this row with a period; the catalog check compares it with 0e834a7's row.
            check(not any(r[1] == key for r in catalog) and any(r[1] == key + '.' for r in catalog), f'the catalog row {key[:50]!r} has no 0e834a7 period')
            compared += 1
            continue
        check([r for r in catalog if r[1] == key] == [r for r in app_text if r[1] == key] and any(r[1] == key for r in catalog),
              f'the catalog row {key[:50]!r} differs from Android')
        compared += 1
    # R.string.tap_marked_court (d376d64 English) and tap_opponent_side_to_serve in six languages.
    issue = journey_texts(read('MultiPong/MPText.swift'), 'issueTexts')
    for name in ('tap_marked_court', 'tap_opponent_side_to_serve'):
        english = android_strings(android_blob(android, ISSUE.format(''))).get(name)
        check(english is not None and swift_literal(english) in sources, f'R.string.{name} is not shown')
        for lang, folder in FOLDERS.items():
            local = android_strings(android_blob(android, ISSUE.format(folder))).get(name)
            check(local is not None and issue.get((english, lang)) == local, f'{name} ({lang}): Android {local!r}, MPText {issue.get((english, lang))!r}')
            compared += 1
    # Android's texts (EN/HE) at the iOS call sites.
    guide = android_blob(android, KT + 'cross/CrossPracticeGuide.kt')
    text_kt = android_blob(android, KT + 'cross/CrossText.kt')
    activity = android_blob(android, KT + 'cross/CrossActivity.kt')
    tutorial = android_blob(android, KT + 'cross/CrossTutorial.kt')
    journey = android_blob(android, KT + 'cross/CrossJourneyActivity.kt')
    texts = set(kotlin_pairs(guide, r'AppText\.t\('))
    check(len(texts) == 17, f'Android CrossPracticeGuide texts changed: {len(texts)}')
    texts |= {p for p in kotlin_pairs(text_kt, r'AppText\.t\(') if p[0] in ('Swipe up through the bounced ball to smash', 'Your teammate is setting for you. Wait for the bounce.')}
    texts |= {p for p in kotlin_pairs(activity) if p[0].startswith('Serve: tap another player’s court')}
    texts |= {p for p in kotlin_pairs(tutorial) if p[0].startswith('When the ball reaches your paddle, tap the other player’s court')}
    texts |= {p for p in kotlin_pairs(journey) if p[0] == 'Controls: '}
    check(len(texts) == 23, f'the stage-5 Android texts changed: {len(texts)}')
    for en, he in sorted(texts):
        check(has_pair(sources, en, he), f'MultiPong lacks the Android text {en[:60]!r}')
    compared += len(texts)
    # d0bed3b: the serve card's court-tap template (who / where become iOS who / side).
    serve = [kotlin_template(tutorial, "Tap ${who(lesson.expected)}'s side"), kotlin_template(tutorial, 'הקישו בצד של ${who')]
    swift = [s.replace('${who(lesson.expected)}', '\\(who(lesson.expected))').replace('${where(lesson.expected, false)}', '\\(side(lesson.expected, false))')
              .replace('${where(lesson.expected, true)}', '\\(side(lesson.expected, true))') for s in serve]
    check('"' + swift[0] + '",' in sources and '"' + swift[1] + '")' in sources, 'MultiPong lacks the d0bed3b serve card text')
    compared += 2
    ios_text = read('MultiPong/CrossText.swift')
    ios_journey = read('MultiPong/MPXJourney.swift')
    ios_teams = read('MultiPong/MPXTeams.swift')
    ios_tutorial = read('MultiPong/CrossTutorial.swift')
    ios_controller = read('MultiPong/MPController.swift')
    ios_rooms = read('MultiPong/ModernPongRooms.swift')
    ios_view = read('MultiPong/ModernPongView.swift')
    ios_ui = read('MultiPong/MPXUI.swift')
    ios_result = read('MultiPong/MPXResult.swift')
    ios_feedback = read('MultiPong/CrossScoreFeedback.swift')
    ios_scene = read('MultiPong/CrossScene.swift')
    ios_guide = read('MultiPong/CrossPracticeGuide.swift')
    ios_engine = read('MultiPong/CrossEngine.swift')
    teams_kt = android_blob(android, KT + 'cross/CrossOnlineTeamsActivity.kt')
    match_kt = android_blob(android, KT + 'multiplayer/PrivateMatchActivity.kt')
    play = android_blob(android, KT + 'multiplayer/PlayActivity.kt')
    card_kt = android_blob(android, KT + 'TournamentTableCard.kt')
    result_kt = android_blob(android, KT + 'MatchResultDialog.kt')
    feedback_kt = android_blob(android, KT + 'cross/CrossScoreFeedback.kt')
    court_kt = android_blob(android, KT + 'cross/CrossCourt.kt')
    dialog_kt = android_blob(android, KT + 'GuideDialog.kt')
    layout_kt = android_blob(android, KT + 'MatchSceneLayout.kt')
    spacing_kt = android_blob(android, KT + 'PongSpacing.kt')
    button_kt = android_blob(android, KT + 'PongButton.kt')
    reception_kt = android_blob(android, KT + 'ReceptionCamera.kt')
    rules = [
        # c93e760: CrossPracticeGuide.instruction / tip.
        # v36 (Android 0b03418): the return, backhand and shape lines (and the set tip below) now depend on the control level;
        # check_v36_game compares them with Android 0a88c47.
        (guide, 'p.stage.aimed->if(p.engine.selectedAim==null)t12(he)else t13(he)', ios_guide, 'if p.stage.aimed { return p.engine.selectedAim == nil ? t12(he) : t13(he) }'),
        # c93e760 / 651245f / 971e958 / d376d64: the journey's brief, HUD and Help.
        # v36 (Android 0b03418): the controls line names the level being played, and the brief offers the one app-wide level
        # (ControlSelector, every level explained) instead of naming it; check_screens_v36 compares them with Android 0a88c47.
        (journey, 'private fun controls()=tr("Controls: ","רמת השליטה: ")+ControlChoice.title(CrossControl.BEGINNER.choice,hebrew)', ios_journey,
         'tr("Controls: ", "רמת השליטה: ") + MPControlChoice.title(c.choice, hebrew: hebrew)'),
        (journey, 'text(body,controls(),16f,true)', ios_journey,
         'MPXControlSelector(preferences: model.preferences, hebrew: model.hebrew, ink: MPXMenu.deepInk, explainAll: true) { _ in model.controlChanged() }'),
        (journey, 'controls()+"\\n\\n"+instruction(stage)', ios_journey, 'help = controls() + "\\n\\n" + instruction(stage)'),
        (journey, '"\\u2066${p.successes}\\u00a0/\\u00a0${p.goal}\\u2069 · ♥ ${3-p.mistakes}"', ios_journey,
         '"\\u{2066}\\(p.successes)\\u{00a0}/\\u{00a0}\\(p.goal)\\u{2069} · ♥ \\(3 - p.mistakes)"'),
        (journey, 'else "\\u2066${p.successes}\\u00a0/\\u00a0${p.goal}\\u2069",22f,true)', ios_journey, 'score = "\\u{2066}\\(p.successes)\\u{00a0}/\\u{00a0}\\(p.goal)\\u{2069}"'),
        (journey, 'else if(e.receivingSet)CrossText.receivingSetTip(e,hebrew)else if(e.referee.mayServe(0))getString(R.string.tap_opponent_side_to_serve)else if(p!=null)CrossPracticeGuide.tip(p,hebrew)',
         ios_journey, 'else if e.receivingSet { tip = CrossText.receivingSetTip(e, hebrew) }'),
        # v36 (Android 57c52af / 0b03418): the team serve hint is a catalog row, and Pro swipes (CrossText.teamServeTip).
        # Android 0e834a7 shows it through tr, with a final period (check_feedback_1213).
        (journey, 'getString(R.string.tap_opponent_side_to_serve)', ios_journey,
         'else if e.referee.mayServe(0) { tip = CrossText.teamServeTip(e, hebrew, tap: tr("Tap an opponent’s side to serve.", "הקישו על צד של יריב כדי להגיש.")) }'),
        (journey, 'else if(p!=null)CrossPracticeGuide.tip(p,hebrew)else CrossText.setTip(e,hebrew)', ios_journey, 'else if let p { tip = CrossPracticeGuide.tip(p, hebrew) }'),
        # v36 (Android cd336d3, owner's reports 11 and 21.2): the title, the explanation, then the controls / progress line.
        # v36 strip step (Android 5d4719b progressLine): one isolate for the score (MPHudLines.together, MPScreensV36.swift).
        (journey, '"$title\\n${controls()} · \\u2066$score\\u2069\\n$tip"', ios_journey, 'MPHudLines.together($0, score)'),
        (journey, 'fixedPortraitStatusLines=if(practice==null)3 else 4', ios_journey, 'var hudLines: Int { practice == nil ? 3 : 4 }'),
        # v36 (Android cd336d3 PongHudLines): the progress line is last with a small gap (was 4 lower), and every line is centred.
        (journey, 'override fun updateDrawState(paint:android.text.TextPaint){paint.baselineShift-=dp(4)}', ios_journey,
         '.frame(maxWidth: .infinity).padding(.top, MPHudLines.practiceGap)'),
        (journey, 'AlignmentSpan.Standard(android.text.Layout.Alignment.ALIGN_CENTER),0,line.lastIndexOf(\'\\n\')+1', ios_journey,
         'Text(model.hudTip).multilineTextAlignment(.center)'),
        (layout_kt, 'if(fixedPortraitStatusLines!=null)minLines=if(wide)1 else fixedPortraitStatusLines', ios_journey,
         '.frame(maxWidth: .infinity, minHeight: wide ? nil : fixed, maxHeight: wide ? nil : fixed)'),
        # 971e958: receivingSetTip on the team courts too.
        (text_kt, 'return if(e.referee.phase==RallyPhase.RECEIVABLE)', ios_text, 'if e.referee.phase == .receivable {'),
        (teams_kt, 'g.receivingSet->CrossText.receivingSetTip(g,he)', ios_teams, 'else if game.receivingSet { next = CrossText.receivingSetTip(game, hebrew) }'),
        # d0bed3b: tutorial navigation.
        (tutorial, 'val canGoNext get() = index < lessons.lastIndex', ios_tutorial, 'var canGoNext: Bool { index < lessons.count - 1 }'),
        (activity, 'if(g.canGoBack)actions += back', ios_rooms, 'back: tourCard.canGoBack ?'),
        (activity, 'if(g.canGoNext)actions += next', ios_rooms, 'next: tourCard.canGoNext ?'),
        (activity, 'else prefs.edit().putBoolean("guide_seen",true).apply()', ios_controller, 'if !t.canGoNext { preferences.crossGuideSeen = true }'),
        (activity, 'GuideAction(R.string.guide_next, 0xff58bd8c.toInt()) { if (g.next()) showGuideCard() }', ios_controller, 'if t.next() { showTourCard() }\n    }'),
        (activity, 'val blue = 0xffb8d9ff.toInt()', ios_ui, 'static let blueFill = Color(red: 0xb8 / 255, green: 0xd9 / 255, blue: 1)'),
        (activity, 'GuideAction(R.string.guide_next, 0xff58bd8c.toInt())', ios_ui, 'static let nextFill = Color(red: 0x58 / 255, green: 0xbd / 255, blue: 0x8c / 255)'),
        (activity, 'actions += GuideAction(R.string.guide_show,blue)', ios_rooms, 'MPXGuideAction(title: t("Show me", "הראו לי"), fill: MPXGuideStyle.blueFill)'),
        (activity, 'if(g!=null){if(g.canGoBack){g.back();showGuideCard()}else finish()}', ios_controller, 'if tourCard == nil && t.canGoBack { t.back(); showTourCard() } else { exitLearning() }'),
        (dialog_kt, 'if(buttons.childCount>0)body.addView(buttons,LinearLayout.LayoutParams(-1,-2).apply { topMargin=dp(PongSpacing.ACTION_TOP_DP) })', ios_ui,
         '}.padding(.top, MPSpacing.actionTop)\n            }'),
        # 5375378: the local match's green Play again.
        (activity, 'MatchResultDialog.Action(tr("Play again","לשחק שוב"),0xff83dfad.toInt()){restart()}', ios_rooms,
         'primary: .init(title: t("Play again", "לשחק שוב"), color: 0xff83dfad) { model.closeCrossResult(playAgain: true) }'),
        # 1fc4bc2: status lines from the reading edge (the classic court's stays centred, b0cdeb3).
        # Store setup round 1 (2026-12-24): `s` scales the status strip on an iPad; it is 1 on a phone.
        (activity, 'gravity = Gravity.START or Gravity.CENTER_VERTICAL; textDirection=', ios_rooms, '.frame(maxWidth: .infinity, minHeight: 44 * s, alignment: .leading)'),
        (match_kt, 'status=label("",16f,true).apply {outlined=true;setTextColor(Color.WHITE);gravity=Gravity.START or Gravity.CENTER_VERTICAL;', ios_rooms,
         'Text(text).font(.system(size: 14 * s, weight: .bold)).foregroundStyle(.white).multilineTextAlignment(.leading)'),
        (match_kt, 'status=label("",16f,true).apply {outlined=true;setTextColor(Color.WHITE);gravity=Gravity.CENTER;', ios_view,
         # v36 (Android 0a88c47 MatchText.separated): the same centred status, its separators kept at the ends of lines.
         'Text(MPMatchText.separated(gameStatus)).font(.callout.bold()).multilineTextAlignment(.center)'),
        (teams_kt, 'hint=label("",15f,true).apply{setTextColor(Color.WHITE);gravity=Gravity.START or Gravity.CENTER_VERTICAL;', ios_teams,
         # v36 (Android cd336d3): the team room's hint is centred.
         # Store setup round 1 (2026-12-24): `s` scales the hint on an iPad; it is 1 on a phone.
         'Text(model.hint).font(.system(size: 15 * s, weight: .bold)).multilineTextAlignment(.center)'),
        # d376d64 / 80fc74e: the steady point highlight.
        (feedback_kt, 'const val HOLD=2150L;const val DURATION=2750L', ios_feedback, 'static let hold = 2150\n    static let duration = 2750'),
        (feedback_kt, 'val alpha=if(age<HOLD)255 else ((DURATION-age)*255/(DURATION-HOLD)).toInt()', ios_feedback,
         'return (CrossScoreFeedback.duration - age) * 255 / (CrossScoreFeedback.duration - CrossScoreFeedback.hold)'),
        # dd94c09: the team scoreboard's 4 dp bottom padding.
        (court_kt, 'canvas.drawRoundRect(x,y,x+w,y+h+bottomPadding,12*density,12*density,paint)', ios_scene,
         'CGRect(x: x, y: height - (y + h + bottomPadding), width: max(1, w), height: h + bottomPadding)'),
        (court_kt, 'val bottomPadding=4*density', ios_scene, 'let bottomPadding = 4.0'),
        # d376d64 / b58f0d5 / 6fcb446: the result card.
        (result_kt, 'val colors = intArrayOf(gold, 0xff183e62.toInt(), 0xff104c3b.toInt(), 0xff632d50.toInt())', ios_result,
         'static let accents: [UInt32] = [0xff5b450d, 0xff183e62, 0xff104c3b, 0xff632d50]'),
        (result_kt, 'val gold = 0xff5b450d.toInt()', ios_result, 'static let gold: UInt32 = 0xff5b450d'),
        (result_kt, 'calculateContrast(c,0xff808080.toInt())<4.5)', ios_result, 'for _ in 0..<12 where contrast(c, 0xff808080) < 4.5 { c = blendBlack(c, 0.15) }'),
        (result_kt, 'c=androidx.core.graphics.ColorUtils.blendARGB(c,Color.BLACK,.15f)}', ios_result, 'channel(24, 255) << 24 | channel(16, 0) << 16 | channel(8, 0) << 8 | channel(0, 0)'),
        (result_kt, 'intArrayOf(0x80ffffff.toInt(), 0x80ffffff.toInt())', ios_result, '.fill(FamilyKit.color(0x80ffffff))'),
        # v36 (Android cd336d3, owner's report 17.1): the heading is a blue gradient over a white outline.
        (result_kt, 'readable(0xffff5ba6.toInt()), true).apply {\n            outlined=false', ios_result, 'heading(title, size: wide ? 22 : 26)'),
        (result_kt, 'readable(result.color?:0xff142c42.toInt())', ios_result, 'FamilyKit.color(Self.readable(row.color ?? Self.ink))'),
        (result_kt, 'setShadowLayer(0f, 0f, 0f, Color.TRANSPARENT)', ios_result, '/// Android d376d64: solid lettering without a shadow.'),
        (result_kt, 'panel.addView(actions,LinearLayout.LayoutParams(-1,-2).apply { topMargin=dp(PongSpacing.ACTION_TOP_DP) })', ios_result,
         '.padding(.top, MPSpacing.actionTop)\n        }'),
        # a6c0b9a: tournament tables.
        (play, 'val outer=card(color=blue).apply{tag="tournament-round"}', ios_rooms, 'return card(MPStyle.blue) {'),
        (play, 'inner.addView(TournamentTableCard(this,s,m,through,hebrew,repository!!.uid)', ios_rooms, 'MPXTournamentTable(session: s, match: m, through: through, hebrew: he, localId: model.userID)'),
        (play, '(inner.getChildAt(i).layoutParams as LinearLayout.LayoutParams).apply{topMargin=dp(8);bottomMargin=dp(8)}', ios_rooms,
         'let above: CGFloat = inTable ? 8 - gap : MPSpacing.actionTop - 8'),
        (card_kt, 'if(id==localId)box.addView(TextView(context).apply{text=AppText.t("You","אתם",he);textSize=13f', ios_rooms,
         'Text(MPText.t("You", "אתם", hebrew)).font(.system(size: 13))'),
        # 63466d8 / a7b47a4 / d376d64 / e7f3f27 / b58f0d5: spacing.
        (spacing_kt, 'const val ACTION_TOP_DP = 16', ios_view, 'static let actionTop: CGFloat = 16'),
        (play, 'parent.addView(this,LinearLayout.LayoutParams(-1,-2).apply {setMargins(0,dp(com.appsbybros.minik.pingpong.PongSpacing.ACTION_TOP_DP),0,dp(12))})',
         ios_rooms, '.foregroundStyle(.white).padding(.top, MPSpacing.actionTop)'),
        (play, '(layoutParams as LinearLayout.LayoutParams).apply{topMargin=dp(com.appsbybros.minik.pingpong.PongSpacing.ACTION_TOP_DP);bottomMargin=dp(18)}', ios_rooms,
         '.padding(.top, m.phase == .playing ? MPSpacing.actionTop - 8 : 0).padding(.bottom, m.phase == .playing ? 18 : 0)'),
        (play, '(saveProfile.layoutParams as LinearLayout.LayoutParams).bottomMargin=dp(16)', ios_view,
         '.disabled(!model.connected).padding(.top, MPSpacing.actionTop - gap).padding(.bottom, 16 - gap)'),
        (play, 'box.addView(code,LinearLayout.LayoutParams(-1,-2).apply {topMargin=dp(12);bottomMargin=0})', ios_view, '.padding(.top, MPSpacing.actionTop - gap)\n        }'),
        (journey, 'body.addView(b,LinearLayout.LayoutParams(-1,-2).apply{topMargin=dp(PongSpacing.ACTION_TOP_DP)});return b}', ios_journey,
         '}.buttonStyle(.plain).padding(.top, MPSpacing.actionTop)'),
        (teams_kt, 'body.addView(b,LinearLayout.LayoutParams(-1,-2).apply{topMargin=dp(PongSpacing.ACTION_TOP_DP)});return b', ios_teams,
         '}.buttonStyle(.plain).padding(.top, MPSpacing.actionTop)'),
        (teams_kt, '(body.getChildAt(body.childCount-1).layoutParams as LinearLayout.LayoutParams).apply{topMargin=dp(32);bottomMargin=dp(16)}', ios_teams,
         '.padding(.top, 32 - MPSpacing.actionTop).padding(.bottom, 16)'),
        (reception_kt, '},LinearLayout.LayoutParams(-1,-2).apply { topMargin=(PongSpacing.ACTION_TOP_DP*d).toInt() })', ios_ui, '}.buttonStyle(.plain).padding(.top, MPSpacing.actionTop)'),
        # 6fcb446: word labels one size larger.
        (button_kt, 'super.setTextSize(unit,if(unit==android.util.TypedValue.COMPLEX_UNIT_SP && size in 10f..24f)size+1f else size)', ios_ui,
         # v36 (Android cd336d3 PongTextInk, 84008a8 fitsOneLine): the label's letters on the button's middle (MPButtonLabel).
         'MPButtonLabel(item.title, size: 17, weight: .bold)'),
        (button_kt, 'size+1f', ios_result, 'MPButtonLabel(action.title, size: 19, weight: .bold)'),
        (button_kt, 'size+1f', ios_journey, 'MPButtonLabel(title, size: 18, weight: .semibold)'),
        (button_kt, 'size+1f', ios_teams, 'MPButtonLabel(title, size: 18, weight: .semibold)'),
        (reception_kt, 'textSize=18f;minHeight=(56*d).toInt()', ios_ui, '.font(.system(size: 19, weight: .semibold))'),
    ]
    for kotlin_source, kotlin, swift_source, swift in rules:
        check(kotlin in kotlin_source, f'Android changed: {kotlin[:70]}')
        check(swift in swift_source, f'iOS lacks the Android rule: {swift[:70]}')
    compared += len(rules)
    # Superseded texts and behaviour are gone.
    for old, source, label in [('"Tap the called court to serve"', ios_journey, 'the old serve tip'),
                               ('"Swipe now to smash!"', ios_journey + ios_teams, 'the old smash tip'),
                               ('func role(', ios_journey, 'the brief\'s partner/opponent line'),
                               ('Tap the golden island to aim', ios_journey, 'the old Daily instructions'),
                               ('"Tap the highlighted court to serve"', sources, 'the old tap_marked_court English'),
                               ('/ 220 % 2', ios_feedback, 'the 220 ms blinking highlight'),
                               ('Color(red: 133 / 255, green: 215 / 255, blue: 1)', ios_ui, 'the old light blue Next'),
                               ('Serve: tap your side, drag left or right to aim, then lift.', ios_controller, 'the old Beginner help'),
                               ('Tap when the ball reaches your paddle. Drag sideways to choose the player', ios_tutorial, 'the old Standard hint'),
                               ('.shadow(color: FamilyKit.color(0xaa091c37)', ios_result, 'the result lettering shadow'),
                               ('} else { endTour() }', ios_controller, 'Next ending the guide')]:
        check(old not in source, f'MultiPong/ still has {label}')
    # Owner decision (stage 5): texts of the stage-5 screens that Android leaves in English get iOS-only translations.
    ios_source = read('MultiPong/MPTextIOS.swift')
    ios_rows = ios_only_rows(ios_source)
    used = sources.replace(ios_source, '')
    # v36 (2026-12-06): nor a row of the catalog as generated from Android 0a88c47.
    android_keys = {r[1] for r in app_text} | {r[1] for r in catalog}
    android_templates = [re.compile(r'\A' + '(.*?)'.join(re.escape(p) for p in re.split(r'\{\d+\}', k)) + r'\Z', re.S) for k in android_keys if '{0}' in k]
    outside_app_text = {'Ball hit the net'}  # Android's teamOutcome never passes it through AppText (no "{0} hit the net").
    # The stage-5 rows come first; the 2026-11-10 rows after them are checked by check_ios_fixes.
    check(len(ios_rows) >= STAGE5_IOS_ROWS and len({k for k, _ in ios_rows}) == len(ios_rows), f'MPTextIOS rows changed: {len(ios_rows)}')
    for key, values in ios_rows[:STAGE5_IOS_ROWS]:
        check(key not in android_keys, f'MPTextIOS {key[:40]!r} is an Android catalog row (Android\'s translation must be used)')
        check(key in outside_app_text or not any(t.match(key) for t in android_templates), f'MPTextIOS {key[:40]!r} matches an Android catalog template')
        check(len(values) == 4 and all(v.strip() and v != key for v in values), f'MPTextIOS {key[:40]!r} is not translated into every language')
        check(all(placeholders(v) == placeholders(key) for v in values), f'MPTextIOS {key[:40]!r} has other placeholders')
        call = swift_literal(key)[:-1] if '{0}' not in key else '"' + key.split('{0}')[0]
        check(call in used or key in V36_GAME_UNUSED_IOS_ROWS, f'MPTextIOS {key[:40]!r} is not used')
        compared += 1
    check(len(ios_rows) == STAGE5_IOS_ROWS + IOS_FIX_ROWS and (STAGE5_IOS_ROWS == 0 or ios_rows[STAGE5_IOS_ROWS - 1][0] == "Other team's point"),
          f'the stage-5 MPTextIOS rows are no longer the first {STAGE5_IOS_ROWS}')
    return compared


# ---- 2026-11-10: iOS-only fixes (owner decision): the 2-seat lineup, the host's Loading page, every text translated -----------

# MPTextIOS rows of stage 5 (check_stage5); the rows after them are the 2026-11-10 translations (check_ios_fixes).
# v36 (2026-12-06): Android's catalog at 0a88c47 has 82 of the former 102 rows (the knockout, the online team room, the Back
# question, the connection warnings…), so they left MPTextIOS. The 8 stage-5 rows went with the texts they translated (Android
# 0b03418 reworded the Starter hint, a catalog row now; aefb7b4 replaced the team rally's outcome line): 12 rows of 2026-11-10
# remained. The strip step (2026-12-07) removed "Fit all players" (the camera buttons say Android's "Whole table" / "Follow camera",
# catalog rows since e7fb968): 11 remain.
STAGE5_IOS_ROWS = 0
IOS_FIX_ROWS = 11
# Keys that an Android `{0}` template would fill with English words, so iOS gives them an exact row read before the templates.
TEMPLATE_LEAKS = {'Playing now'}
# MPTextIOS rows no screen shows (none since the strip step removed "Fit all players").
COURT_V36_UNUSED_IOS_ROWS = set()
# Texts of the Simple experience (ModernPongView's classic single-player menu, guide, help, settings and status; MPTutorial). The
# Multi Ping Pong app only opens the full experience (PingPongOnlyRootView), and Minik Math Plus uses Sources/ModernPong, so
# these texts never show; they stay as on Android.
SIMPLE_ONLY = {
    'MINIK Ping Pong', 'Good game!', 'Minik level', 'Start a new game', 'Continue game', 'Return and aim', 'Beginner, Standard and Pro',
    'Don’t show the guide automatically', 'Well done! The ball landed in the right area.',
    'Try again. Watch the timing and where the ball lands.',
    'Waiting for the other player to return…', 'Tap a point on the table to aim your serve', 'Swipe forward through the ball to serve',
    'The ball landed outside', 'Two bounces — point', 'The serve must bounce on both sides', 'Tap to return · Swipe diagonally to aim',
    'Beginner: move into place for an automatic hit; a small sideways swipe aims it. Opponent skill comes from your chosen house player.',
    'Pro: precise timing and power. Opponent skill comes from your chosen house player.',
    'Standard: tap or swipe; faster swipes add power. Opponent skill comes from your chosen house player.',
    'Beginner hits automatically when your paddle is in place. Easy, Medium and Hard use forgiving taps and diagonal swipes. Super hard requires precise swipes.',
    'Tap any point on the table to aim your serve. The first bounce is on your side; the second is on the opponent’s side.',
    'Tap when the ball reaches your paddle for a forgiving return that keeps its natural sideways direction. Swipe diagonally forward and left or right to choose the landing side, including a wide cross-table shot.',
    'Beginner is the default: move the paddle into the ball’s path and it hits automatically. Standard allows taps and forgiving diagonal swipes. Pro requires precise swipe timing, direction and power. House players have their own power, forehand, backhand and serve skills.',
}
# Deliberately English everywhere: the app's name (Android keeps "Multiplayer Ping Pong" in every catalog translation, e.g. "¡Juguemos
# a Multiplayer Ping Pong!") and the subject of the feedback e-mail the developers receive.
KEPT_ENGLISH = {'Multiplayer Ping Pong', 'Multiplayer Ping Pong feedback'}
# Files whose literals are not English interface texts: the catalogs and MPText's own tables, MPResultWords' six-language switch,
# the nickname words and house-player names (never translated), and the Simple experience's tutorial.
TEXT_FILES_SKIPPED = {'MPTextCatalog.swift', 'MPTextIOS.swift', 'MPText.swift', 'MPXResult.swift', 'MPPreferences.swift', 'MPRoster.swift',
                      'MPTutorial.swift'}
# Literals that are never shown: decoding errors (CrossStateError), MPError's raw values (PlayActivity.error shows its own
# explanations), CrossTeamRoom's failure keys (the team screen shows its own explanations), the family link (FamilyText).
NOT_SHOWN_BEFORE = re.compile(r'(CrossStateError\.invalid\(|\bcase \w+ = |static let (code|notFound|newer|started|full|restore|interrupted) = |'
                              r'FamilyMessages\.text\(|let note = |if MPText\.language == "en" \{ return )$')
# Android resource strings shown through MPText.issue / MPText.journey (their own six-language tables, compared with Android's
# issue_review.xml and journey.xml in --android mode).
RESOURCE_CALL_BEFORE = re.compile(r'MPText\.(issue|journey)\([^\n]*$')


def swift_literals(text):
    """(offset, value) of every Swift string literal outside comments; each interpolation becomes U+0001."""
    i, n = 0, len(text)
    while i < n:
        if text.startswith('//', i):
            j = text.find('\n', i)
            i = n if j < 0 else j
            continue
        if text.startswith('/*', i):
            j = text.find('*/', i)
            i = n if j < 0 else j + 2
            continue
        if text.startswith('"""', i):
            j = text.find('"""', i + 3)
            yield i, text[i + 3:j]
            i = j + 3
            continue
        if text[i] != '"':
            i += 1
            continue
        start, i, out = i, i + 1, []
        while text[i] != '"':
            c = text[i]
            if c != BACKSLASH:
                out.append(c)
                i += 1
                continue
            e = text[i + 1]
            if e == '(':
                depth, i = 1, i + 2
                while depth:
                    if text[i] == '(':
                        depth += 1
                    elif text[i] == ')':
                        depth -= 1
                    elif text[i] == '"':
                        i += 1
                        while text[i] != '"':
                            i += 2 if text[i] == BACKSLASH else 1
                    i += 1
                out.append('\x01')
            elif e == 'u':
                j = text.index('}', i)
                out.append(chr(int(text[i + 3:j], 16)))
                i = j + 1
            else:
                out.append({'n': '\n', 't': '\t', 'r': '\r', '0': '\0'}.get(e, e))
                i += 2
        yield start, ''.join(out)
        i += 1


def template_patterns(rows, longest_first):
    """[(key, regex)] of the `{n}` keys, in MPText.t order (Android: longest first, catalog order on ties)."""
    keyed = [(k, idx) for idx, k in enumerate(rows) if re.search(r'\{\d+\}', k)]
    if longest_first:
        keyed.sort(key=lambda item: (-len(item[0].encode('utf-16-le')) // 2, item[1]))
    return [(k, re.compile(r'\A' + '(.*?)'.join(re.escape(p) for p in re.split(r'\{\d+\}', k)) + r'\Z', re.S)) for k, _ in keyed]


def shown_translation(en, android, ios, android_templates, ios_templates):
    """How MPText.t shows `en` in a catalog language: 'android', 'ios', or None when it stays English or a template would fill it
    with English words of `en` itself (U+0001 marks the caller's interpolations)."""
    if en in android:
        return 'android'
    if en in ios:
        return 'ios'
    for templates, source in ((android_templates, 'android'), (ios_templates, 'ios')):
        for _, pattern in templates:
            m = pattern.match(en)
            if m:
                return None if any(re.search('[A-Za-z]', g.replace('\x01', '')) for g in m.groups()) else source
    trimmed = en.strip()
    if trimmed != en and trimmed in android:
        return 'android'
    if en.startswith(' · '):
        return shown_translation(en[3:], android, ios, android_templates, ios_templates)
    return None


def interface_text(value):
    """An English text a person reads: words with a space, a capitalised word, or "OK" (not keys, identifiers or asset names)."""
    if re.search('[֐-׿؀-ۿऀ-ॿ]', value) or not re.search('[A-Za-z]{2}', value):
        return False
    if ' ' in value.strip() and not re.fullmatch(r'[\w./:\-]+', value.strip()):
        return True
    return value == 'OK' or re.fullmatch(r'[A-Z][a-z]+[!?.…]?', value) is not None


def check_ios_fixes(android, sources):
    """The 2026-11-10 iOS-only fixes (owner decision): the 2-seat friendly never restores a lineup, the host is never kept behind
    the Loading page while their own Ready is needed, and no MultiPong text falls back to English in Spanish, Arabic, Hindi or
    Dutch (every interface literal resolves to an Android catalog row or an MPTextIOS row, and no call site writes English and
    Hebrew only)."""
    compared = 0
    # v36 (2026-12-06): the rows of the catalog as generated from Android 0a88c47 (--android compares it with Android).
    app_text = swift_rows(CATALOG.read_text(encoding='utf-8'))
    catalog_rows = {r[1]: r[2] for r in app_text}
    ios_source = read('MultiPong/MPTextIOS.swift')
    ios_rows = ios_only_rows(ios_source)
    ios = dict(ios_rows)
    android_templates = template_patterns(list(catalog_rows), True)
    ios_templates = template_patterns([k for k, _ in ios_rows], False)
    used = sources.replace(ios_source, '')
    # The new MPTextIOS rows: not Android keys, not taken by an Android template (unless it would fill them with English), translated
    # into every language (Arabic in Arabic letters, Hindi in Devanagari, no bidi controls), placeholders kept, used in MultiPong.
    new_rows = ios_rows[STAGE5_IOS_ROWS:]
    check(len(new_rows) == IOS_FIX_ROWS, f'MPTextIOS 2026-11-10 rows changed: {len(new_rows)}')
    bidi = re.compile('[‎‏‪-‮⁦-⁩]')
    for key, values in new_rows:
        check(key not in catalog_rows, f'MPTextIOS {key[:40]!r} is an Android catalog row (Android\'s translation must be used)')
        taken = next((p for _, p in android_templates if p.match(key)), None)
        if key in TEMPLATE_LEAKS:
            check(taken is not None and shown_translation(key, catalog_rows, {}, android_templates, []) is None,
                  f'MPTextIOS {key[:40]!r} is listed as a template leak but no Android template fills it with English')
        else:
            check(taken is None, f'MPTextIOS {key[:40]!r} matches an Android catalog template')
        check(len(values) == 4 and all(v.strip() and v != key for v in values), f'MPTextIOS {key[:40]!r} is not translated into every language')
        check(all(placeholders(v) == placeholders(key) for v in values), f'MPTextIOS {key[:40]!r} has other placeholders')
        check(not any(bidi.search(v) for v in values), f'MPTextIOS {key[:40]!r} has a bidi control character')
        if len(values) == 4 and re.search('[A-Za-z]{2}', key):
            check(re.search('[؀-ۿ]', values[1]), f'MPTextIOS {key[:40]!r}: the Arabic text has no Arabic letters')
            check(re.search('[ऀ-ॿ]', values[2]), f'MPTextIOS {key[:40]!r}: the Hindi text is not in Devanagari')
        parts = [p for p in key.split('{0}') if p.strip()]
        check(all(swift_literal(p)[1:-1] in used for p in parts) or key in COURT_V36_UNUSED_IOS_ROWS, f'MPTextIOS {key[:40]!r} is not used')
        compared += 1
    # No MultiPong interface text falls back to English: every English literal a person can read resolves to a row, unless it is
    # Simple-experience only or deliberately English (both listed above, and both still in the sources).
    seen_simple, seen_kept = set(), set()
    text_source = read('MultiPong/MPText.swift')
    for path in sorted((ROOT / 'MultiPong').glob('*.swift')):
        if path.name in TEXT_FILES_SKIPPED:
            continue
        text = path.read_text(encoding='utf-8')
        for offset, value in swift_literals(text):
            if not interface_text(value):
                continue
            before = text[max(0, offset - 80):offset]
            if NOT_SHOWN_BEFORE.search(before):
                continue
            # A literal on the line of an MPText.issue / journey call with its own six-language row; other literals of that line
            # (a tr(...) beside it) are checked like any text.
            if RESOURCE_CALL_BEFORE.search(before) and swift_literal(value) + ': [' in text_source:
                continue
            if value in SIMPLE_ONLY:
                seen_simple.add(value)
                continue
            if value in KEPT_ENGLISH:
                seen_kept.add(value)
                continue
            line = text.count('\n', 0, offset) + 1
            check(shown_translation(value, catalog_rows, ios, android_templates, ios_templates) is not None,
                  f'{path.name}:{line}: {value[:60]!r} stays English in Spanish, Arabic, Hindi and Dutch')
            compared += 1
    check(seen_simple == SIMPLE_ONLY, f'SIMPLE_ONLY lists texts no longer in MultiPong/: {sorted(SIMPLE_ONLY - seen_simple)}')
    check(seen_kept == KEPT_ENGLISH, f'KEPT_ENGLISH lists texts no longer in MultiPong/: {sorted(KEPT_ENGLISH - seen_kept)}')
    # No call site picks between English and Hebrew alone: an EN/HE-only helper, a Hebrew/English literal ternary, or `if he { return
    # "<Hebrew>" }` before English returns (MPResultWords' language switch and the name lists are outside these patterns).
    for path in sorted((ROOT / 'MultiPong').glob('*.swift')):
        if path.name in TEXT_FILES_SKIPPED:
            continue
        text = path.read_text(encoding='utf-8')
        check(not re.search(r'\{\s*(hebrew|he)\s*\?\s*he\s*:\s*en\s*\}', text), f'{path.name}: an English/Hebrew-only tr helper')
        for m in re.finditer(r'\?\s*"([^"\n]*)"\s*:\s*"([^"\n]*)"', text):
            a, b = m.group(1), m.group(2)
            hebrew = [bool(re.search('[֐-׿]', s)) for s in (a, b)]
            latin = [bool(re.search('[A-Za-z]{2}', s)) and not h for s, h in zip((a, b), hebrew)]
            check(not ((hebrew[0] and latin[1]) or (hebrew[1] and latin[0])),
                  f'{path.name}:{text.count(chr(10), 0, m.start()) + 1}: an English/Hebrew-only choice {a[:30]!r} / {b[:30]!r}')
        for m in re.finditer(r'if (he|hebrew) \{ return "[^"\n]*[֐-׿]', text):
            # Allowed when the other languages still go through MPText right after it (CrossText's missed-shot line).
            check('MPText.t(' in text[m.end():m.end() + 400],
                  f'{path.name}:{text.count(chr(10), 0, m.start()) + 1}: an English/Hebrew-only branch')
    compared += 1
    # Fix 1: only 3/4-seat tables save or restore a lineup; a stale `friendlyRoster2` is cleared; the review belongs to its room.
    controller = read('MultiPong/MPController.swift')
    for rule in ['s.participants.values.filter({ $0.bot == nil }).count == 1, s.tableSize >= 3 else { return }',
                 'if s.tableSize < 3 {\n            if !preferences.friendlyRoster(s.tableSize).isEmpty { preferences.setFriendlyRoster(s.tableSize, "") }',
                 'var reviewRestoredRoster: Bool { reviewRestoredRoom != nil && reviewRestoredRoom == session?.id }',
                 'reviewRestoredRoom = ready.id',
                 # Fix 2: no Loading page while this player's own Ready is still needed, before and after the transaction.
                 '!((try? change(s)).map { awaitsOwnReady($0) } ?? false) { loadingMatch = true }',
                 'if updated != nil, self.loadingMatch, self.session?.code == code, let room = latest ?? updated, self.awaitsOwnReady(room) {',
                 'guard s.kind == .friendly, s.state == "ACTIVE", MPRules.friendlyHouseReady(s, actor: uid) == s else { return false }',
                 # Fix 3 call sites: the team room through MPText, the knockout's place number.
                 ]:
        check(rule.replace('\n', '\r\n') in controller or rule in controller, f'MPController lacks the 2026-11-10 fix: {rule[:70]}')
        compared += 1
    check('s.tableSize > 1 else { return }' not in controller, 'MPController still saves 2-seat lineups')
    check('func tr(_ en: String, _ he: String) -> String { MPText.t(en, he, hebrew) }' in read('MultiPong/MPXTeams.swift'),
          'the online team room does not translate through MPText')
    check('let place = !he && MPText.columns.contains(MPText.language) ? String(rank) : ordinal(rank)' in read('MultiPong/MPKnockout.swift'),
          'the tournament place keeps an English ordinal in translations')
    return compared + 3


# ---- v36 game round (2026-12-06): the rules, engine and controls of Android 0a88c47 (aefb7b4, 0b03418, 21237ac, ef36941) ------

# The Android commit the v36 game port follows (the game and screens steps' merge). STAGE1_COMMIT stays at dd94c09 (the older
# stage checks; the ones v36 replaced say so where they were); the strip step moved ANDROID_COMMIT to the round's final 1600b08.
V36_GAME_COMMIT = '0a88c47df1e75fa5f66e1afc92d6ea7b4a34dc66'
# MPTextIOS rows the v36 game port no longer shows. The screens round removed the seven team-outcome rows (Android aefb7b4 replaced
# that line with catalog phrases), so none is left.
V36_GAME_UNUSED_IOS_ROWS = set()


def v36_game_blob(android, rel):
    result = subprocess.run(['git', '-C', str(android), 'show', f'{V36_GAME_COMMIT}:{rel}'], capture_output=True)
    if result.returncode != 0:
        raise OSError(f'{rel} is missing at {V36_GAME_COMMIT[:7]}')
    return result.stdout.decode('utf-8')


def check_v36_game(android, sources):
    """The v36 game port against Android 0a88c47: sender scoring (aefb7b4), the house targets and sets (aefb7b4), the serve turn
    (aefb7b4), the local swing and tap window (0b03418), the classic tap (0b03418), the app-wide control default (0b03418), the
    practice texts per level (0b03418) and every English/Hebrew pair of the ported text files."""
    compared = 0
    ios_engine = read('MultiPong/CrossEngine.swift')
    ios_shots = read('MultiPong/CrossShots.swift')
    ios_stance = read('MultiPong/CrossStance.swift')
    ios_classic = read('MultiPong/MPEngine.swift')
    ios_guide = read('MultiPong/CrossPracticeGuide.swift')
    ios_practice = read('MultiPong/CrossPractice.swift')
    ios_knockout = read('MultiPong/MPKnockout.swift')
    ios_referee = read('MultiPong/CrossReferee.swift')
    ios_group = read('MultiPong/MPGroupMatch.swift')
    ios_targets = read('MultiPong/HouseTargets.swift')
    ios_room_end = read('MultiPong/TeamRoomEnd.swift')
    ios_teams = read('MultiPong/CrossTeams.swift')
    engine = v36_game_blob(android, KT + 'cross/CrossEngine.kt')
    shots = v36_game_blob(android, KT + 'cross/CrossShots.kt')
    stance = v36_game_blob(android, KT + 'cross/CrossStance.kt')
    modern = v36_game_blob(android, KT + 'ModernGame.kt')
    guide = v36_game_blob(android, KT + 'cross/CrossPracticeGuide.kt')
    practice = v36_game_blob(android, KT + 'cross/CrossPractice.kt')
    choice = v36_game_blob(android, KT + 'multiplayer/ControlChoice.kt')
    referee = v36_game_blob(android, KT + 'cross/CrossReferee.kt')
    group = v36_game_blob(android, KT + 'multiplayer/GroupMatch.kt')
    targets = v36_game_blob(android, KT + 'cross/HouseTargets.kt')
    room_end = v36_game_blob(android, KT + 'cross/TeamRoomEnd.kt')
    reception = v36_game_blob(android, KT + 'ReceptionAssist.kt')
    # The local stroke of the tapping levels (0b03418): the swing starts LOCAL_WINDUP before the planned contact.
    stroke = re.search(r'fun localStroke\(control: CrossControl\) = when\(control\)\{CrossControl\.PRO->Stroke\(\);'
                       r'else->Stroke\(LOCAL_WINDUP,([.\d]+),([.\d]+),([.\d]+)\)\}', engine)
    windup = re.search(r'const val LOCAL_WINDUP = ([.\d]+)', engine)
    ios_stroke = re.search(r'case \.beginner, \.standard, \.starter: return MPStroke\(contactAt: localWindup, windowEnd: ([.\d]+), '
                           r'followEnd: ([.\d]+), total: ([.\d]+)\)', ios_engine)
    ios_windup = re.search(r'static let localWindup = ([.\d]+)', ios_engine)
    check(stroke and windup and ios_stroke and ios_windup and
          [number(v) for v in windup.groups() + stroke.groups()] == [number(v) for v in ios_windup.groups() + ios_stroke.groups()],
          'the v36 local stroke differs from Android localStroke / LOCAL_WINDUP')
    check('case .pro: return MPStroke()' in ios_engine, 'Pro\'s local stroke is not the swipe stroke')
    compared += 2
    # Numbers: Kotlin `const val NAME = <number>` against Swift `static let name = <number>`.
    for kotlin_source, swift_source, pairs in [
            (stance, ios_stance, [('HAND', 'hand'), ('HOUSE_FOREHAND_BIAS', 'houseForehandBias'), ('CLASSIC_CONTACT_Y', 'classicContactY'),
                                  ('STARTER_EARLY', 'starterEarly'), ('STANDARD_EARLY', 'standardEarly'), ('STARTER_NEAR', 'starterNear'),
                                  ('STANDARD_NEAR', 'standardNear'), ('STARTER_LATE', 'starterLate'), ('STANDARD_LATE', 'standardLate'),
                                  ('BEGINNER_LATE', 'beginnerLate')]),
            (shots, ios_shots, [('SET_EXTRA', 'setExtra'), ('SET_MIN', 'setMin'), ('SET_MAX', 'setMax'), ('QUICK_SET_EXTRA', 'quickSetExtra'),
                                ('QUICK_SET_MIN', 'quickSetMin'), ('QUICK_SET_MAX', 'quickSetMax'), ('TAP_DEPTH', 'tapDepth'),
                                ('SET_DEPTH', 'setDepth')]),
            (targets, ios_targets, [('LIMIT', 'limit')]),
            (reception, ios_teams, [('START', 'start'), ('FULL', 'full')])]:
        for kotlin_name, swift_name in pairs:
            k = re.search(r'\bconst val ' + kotlin_name + r' = ([.\d]+)\r?\n', kotlin_source)
            s = re.search(r'\bstatic let ' + swift_name + r' = ([.\d]+)\r?\n', swift_source)
            check(k and s and number(k.group(1)) == number(s.group(1)), f'{swift_name} differs from Android {kotlin_name} at {V36_GAME_COMMIT[:7]}')
            compared += 1
    rules = [
        # aefb7b4: a bad return scores for the sender (also in the house-only simulation); a bad serve for nobody.
        (referee, 'sender = striker; striker = seat; receiver = null; hits++; phase = RallyPhase.TO_RECEIVER', ios_referee,
         'sender = striker; striker = seat; receiver = nil; hits += 1; phase = .toReceiver'),
        (referee, 'return if (kind == RallyKind.MISSED) miss() else resolve(kind, striker, if (kind == RallyKind.BAD_SERVE) null else sender)',
         ios_referee, 'return kind == .missed ? miss() : resolve(kind, striker, gainer: kind == .badServe ? nil : sender)'),
        (referee, 'sender = s.sender.takeIf { s.hits > 0 && it != s.striker }', ios_referee,
         'if let restored = s.sender, s.hits > 0, restored != s.striker { sender = restored } else { sender = nil }'),
        (group, 'sender=striker;striker=next;hits++', ios_group, 'sender = striker; striker = next; hits += 1'),
        (group, 'if(fault) {scores[striker]=max(0,scores[striker]-1);faults[striker]++;sender?.let {scores[it]++;won[it]++}}', ios_group,
         'if let s = sender { scores[s] += 1; won[s] += 1 }'),
        (group, 'val scorer=if(fault)sender else striker', ios_group, 'let scorer = fault ? sender : striker'),
        # aefb7b4: house targets (no human waits more than LIMIT hits), free team targets and a set about one time in three.
        (engine, 'const val SET_SHARE = 1.0 / 3', ios_engine, 'static let setShare = 1.0 / 3'),
        (engine, 'private val freeTargets get() = exercise == null && teamLesson == null && variedTargets', ios_engine,
         'private var freeTargets: Bool { exercise == nil && teamLesson == nil && variedTargets }'),
        (engine, 'else due?.let { it == mate } ?: (house.random.nextDouble() < SET_SHARE)', ios_engine,
         'else { shouldSet = house.random.nextDouble() < CrossEngine.setShare }'),
        (engine, 'else due ?: house.strategy.target(referee.striker, house.random, opponents, lane)', ios_engine,
         'else { target = house.strategy.target(referee.striker, random: &house.random, candidates: opponents, lane: lane) }'),
        (engine, 'if (exercise == null) targets.hit(predicted)', ios_engine, 'if exercise == nil { targets.hit(predicted) }'),
        (engine, 'state.houseTargets?.let(targets::restore)', ios_engine, 'if let counts = state.houseTargets { targets.restore(counts) }'),
        (engine, 'quick = shouldSet && kind(mate!!) == SeatKind.HOUSE)', ios_engine, 'let quick = shouldSet && mate.map { kind($0) == .house } == true'),
        (practice, 'variedTargets=false)', ios_practice, 'variedTargets: false)'),
        (shots, 'fun setTime(normal:Double,quick:Boolean)=if(quick)(normal+QUICK_SET_EXTRA).coerceIn(QUICK_SET_MIN,QUICK_SET_MAX)\n        else (normal+SET_EXTRA).coerceIn(SET_MIN,SET_MAX)',
         ios_shots, 'quick ? (normal + quickSetExtra).mpClamp(quickSetMin, quickSetMax) : (normal + setExtra).mpClamp(setMin, setMax)'),
        (shots, 'val time=setTime(flightTime(g,t,from,height,target,pace),quick)', ios_shots,
         'let time = setTime(flightTime(g, t, from: from, height: height, target: target, pace: pace), quick: quick)'),
        (engine, 'return CrossShots.raisedPass(geometry,physics,from,height,to,pace,quick)', ios_engine,
         'return CrossShots.raisedPass(geometry, physics, from: from, height: height, target: to, pace: pace, quick: quick)'),
        # aefb7b4: the serve's own-side bounce turns the ball at most MAX_SERVE_TURN.
        (shots, 'val SERVE_SPIN = 15 * PI / 180', ios_shots, 'static let serveSpin = 15 * Double.pi / 180'),
        (shots, 'val MAX_SERVE_TURN = 20 * PI / 180', ios_shots, 'static let maxServeTurn = 20 * Double.pi / 180'),
        # 0b03418: the stance, the tap window around the planned contact and the late limit; the default footwork reach.
        (stance, 'const val BODY = CrossGeometry.HALF + .05', ios_stance, 'static let bodyLimit = CrossGeometry.half + 0.05'),
        (stance, 'const val ANCHOR_LEFT = -CrossGeometry.STRIKE_HALF', ios_stance, 'static let anchorLeft = -CrossGeometry.strikeHalf'),
        (stance, 'const val ANCHOR_RIGHT = BODY + HAND', ios_stance, 'static let anchorRight = bodyLimit + hand'),
        (stance, 'const val CLASSIC_LENGTH = 2 * CrossGeometry.REACH', ios_stance, 'static let classicLength = 2 * CrossGeometry.reach'),
        (engine, 'val localFootworkRight:Double=CrossStance.ANCHOR_RIGHT', ios_engine,
         'self.localFootworkRight = localFootworkRight ?? CrossStance.anchorRight'),
        (engine, 'val LOCAL_WINDUP_TICKS = ceil(LOCAL_WINDUP / STEP - 1e-9).toLong()', ios_engine,
         'static let localWindupTicks = Int64(ceil(localWindup / step - 1e-9))'),
        (engine, 'return CrossTiming.armable(control,(plan.tick-ticks)*STEP,ball.position.distance(plan.point),referee.mayStrike(local)) &&\n            CrossStance.reaches(localBody(),geometry.toLocal(local,plan.point).u,localTolerance())',
         ios_engine, 'return CrossTiming.armable(control, wait: Double(plan.tick - ticks) * CrossEngine.step, distance: ball.position.distance(plan.point),\n                                   bounced: referee.mayStrike(local)) &&\n            CrossStance.reaches(localBody(), geometry.toLocal(local, plan.point).u, localTolerance())'),
        (engine, 'val late = (CrossTiming.late(control) / STEP).roundToLong()', ios_engine,
         'let late = Int64((CrossTiming.late(control) / CrossEngine.step).rounded())'),
        (engine, 'if (plan == null || localSwing || ticks < plan.tick - LOCAL_WINDUP_TICKS || ticks > plan.tick) return', ios_engine,
         'guard let plan, !localSwing, ticks >= plan.tick - CrossEngine.localWindupTicks, ticks <= plan.tick else { return }'),
        # 0b03418: the classic table's tap starts a return only once the ball is close for the level.
        (modern, 'else if (flight?.let { !it.resolved && it.striker==Player.MINIK && tapClose(it) }==true) {', ios_classic,
         'else if flight.map({ !$0.resolved && $0.striker == .minik && tapClose($0) }) == true {'),
        (modern, 'if(difficulty==Difficulty.EASY)com.appsbybros.minik.pingpong.cross.CrossControl.STARTER else com.appsbybros.minik.pingpong.cross.CrossControl.STANDARD,\n        f.position.y,f.velocity.y,childReturnOpen)',
         ios_classic, 'CrossTiming.classicArmable(level == .medium ? .starter : .standard, y: f.position.y, vy: f.velocity.y, bounced: childReturnOpen)'),
        # 0b03418: one app-wide level, Starter by default.
        (choice, 'val ORDER=listOf(4,1,0,3)', ios_knockout, 'static let order = [4, 1, 0, 3]'),
        (choice, 'val DEFAULT=ORDER[1]', ios_knockout, 'static let defaultValue = order[1]'),
        # 0b03418: the practice lessons at every level.
        (guide, 'CrossSkill.RETURN,CrossSkill.DEFEND->meet(he,c)+"\\n\\n"+t1(he)', ios_guide, 'case .returning, .defend: return meet(he, c) + "\\n\\n" + t1(he)'),
        (guide, 'CrossSkill.BACKHAND->t2(he)+"\\n\\n"+t5(he)+" "+toSpot(he,c)', ios_guide, 'case .backhand: return t2(he) + "\\n\\n" + t5(he) + " " + toSpot(he, c)'),
        (guide, 'CrossSkill.SHAPE->t4(he)+"\\n\\n"+t2(he)+" "+toSpot(he,c)', ios_guide, 'case .shape: return t4(he) + "\\n\\n" + t2(he) + " " + toSpot(he, c)'),
        (guide, 'p.stage.skill==CrossSkill.SET->CrossText.setTip(p.engine,he)?:if(p.control==CrossControl.BEGINNER)t14(he)else', ios_guide,
         'return p.control == .beginner ? t14(he) : MPText.t("Drag your player into the ball\'s path."'),
        # 21237ac: the team room's result tail.
        (room_end, 'const val TAIL_MS = 1650L', ios_room_end, 'static let tailMs: Int64 = 1650'),
    ]
    for kotlin_source, kotlin, swift_source, swift in rules:
        check(kotlin in kotlin_source, f'Android {V36_GAME_COMMIT[:7]} changed: {kotlin[:70]}')
        check(swift.replace('\n', '\r\n') in swift_source or swift in swift_source, f'iOS lacks the v36 Android rule: {swift[:70]}')
    compared += len(rules)
    check(ios_engine.count('if exercise == nil { targets.hit(predicted) }') == engine.count('if (exercise == null) targets.hit(predicted)'),
          'the house targets do not count every hit Android counts')
    # The rules v36 replaced are gone.
    for old, source, label in [('strikeHalf + 0.50', sources, 'the learning courts\' wider footwork'),
                               ('(normal + 0.55).mpClamp(1.65, 3.0)', ios_shots, 'the 3-second set'),
                               ('$0.position.y >= 0.60', ios_classic, 'the classic tap from y .60'),
                               ('let depth = control == .starter ?', ios_engine, 'the travelling-ball tap depth'),
                               ('return at.v >= (control == .starter ? 0.25 : 0.55)', ios_engine, 'the depth-based canAimReturn')]:
        check(old not in source, f'MultiPong still has {label} ({old})')
        compared += 1
    # Every English/Hebrew pair of the ported text files is at an iOS call site.
    for rel in ('cross/CrossText.kt', 'cross/CrossPracticeGuide.kt', 'cross/CrossTutorial.kt', 'multiplayer/ControlChoice.kt'):
        text = v36_game_blob(android, KT + rel)
        pairs = []
        for starter in (r'\btr\(', r'AppText\.t\(', r'\bt\(', r'\bphrase\('):
            pairs += [p for p in kotlin_pairs(text, starter) if p not in pairs]
        check(len(pairs) >= 4, f'no English/Hebrew pairs read from {rel}')
        for en, he in pairs:
            check(has_pair(sources, en, he), f'MultiPong lacks the v36 Android text of {rel}: {en[:50]!r}')
            compared += 1
    return compared


# ---- v36 screens round (2026-12-06): menus, dialogs, flows and texts of Android 0a88c47 (cd336d3, 0b03418, 95fd3e6, 4c4a339,
# 84008a8, 21237ac, 57c52af, ef36941; the camera round's merges are not part of it) -------------------------------------------

# The Android commit before the round: the round's new EN/HE texts of the screens are the ones added since then.
V36_SCREENS_BASE = '1626d6a1a709e2a0fad6de75da9bfe504f08311b'
# The Starter return hint Android 0b03418 reworded (check_stage1 compares the dd94c09 texts): old text -> new text.
V36_REPLACED_STARTER = {
    'Move into reach, then tap or swipe early to aim. Starter gives you a longer return window.':
        'Move into reach, then tap or swipe when the ball comes close to aim. Starter gives you a longer return window.',
}
# The Android screens of the round whose new EN/HE texts must be at an iOS call site.
V36_SCREENS_FILES = ['multiplayer/PlayActivity.kt', 'cross/CrossJourneyActivity.kt', 'cross/CrossOnlineTeamsActivity.kt',
                     'multiplayer/PrivateMatchActivity.kt', 'cross/CrossActivity.kt', 'ControlSelectorUi.kt', 'TeamVictoryView.kt',
                     'TeamLobbyCards.kt', 'BotPicker.kt', 'multiplayer/NicknameRow.kt', 'MatchResultDialog.kt', 'GuideDialog.kt',
                     'PongOrientationHint.kt']
# New texts of those files that iOS shows another way.
V36_SCREENS_TEXTS_ELSEWHERE = {
    # MPXLandscapeTipProbe shows it through its six-language MPText.issue row (7254ab2), Hebrew included.
    'You can also play in landscape.': 'MPText.issue("You can also play in landscape.")',
}
# Files whose literals are not interface texts paired with Hebrew (the catalogs, MPText's tables, the six-language result words,
# house-player names): the language scan skips them, as Android's LanguageCoverageTest skips the localization package.
V36_PAIR_FILES_SKIPPED = {'MPTextCatalog.swift', 'MPTextIOS.swift', 'MPText.swift', 'MPRoster.swift'}


def v36_literal_spans(text):
    """(start, end, value) of the Swift string literals of `text` (comments skipped; an interpolation becomes U+0001)."""
    spans = []
    for start, value in swift_literals(text):
        if text.startswith('"""', start):
            end = text.find('"""', start + 3) + 3
        else:
            i = start + 1
            while text[i] != '"':
                if text[i] == BACKSLASH and text[i + 1] == '(':
                    depth, i = 1, i + 2
                    while depth:
                        if text[i] == '(':
                            depth += 1
                        elif text[i] == ')':
                            depth -= 1
                        elif text[i] == '"':
                            i += 1
                            while text[i] != '"':
                                i += 2 if text[i] == BACKSLASH else 1
                        i += 1
                    continue
                i += 2 if text[i] == BACKSLASH else 1
            end = i + 1
        spans.append((start, end, value))
    return spans


def v36_block(source, header):
    """The top-level declaration of `source` that starts with `header`, up to its closing brace at the line start."""
    start = source.find(header)
    if start < 0:
        return ''
    end = source.find('\n}\n', start)
    return source[start:] if end < 0 else source[start:end + 2]


def v36_hebrew(value):
    return re.search('[\u0590-\u05ff]', value) is not None


def v36_english(value):
    return not v36_hebrew(value) and re.search('[A-Za-z]', value.replace('\x01', '')) is not None


def v36_en_he_pairs(text):
    """Android LanguageCoverageTest `pairs`: every English literal next to a Hebrew one (`"en", "he"`), and both texts of a
    Hebrew/English literal choice (`he ? "…" : "…"`), as (offset, english)."""
    spans = v36_literal_spans(text)
    found = []
    for (s1, e1, a), (s2, e2, b) in zip(spans, spans[1:]):
        between = text[e1:s2].strip()
        if between == ',' and v36_english(a) and v36_hebrew(b):
            found.append((s1, a))
        elif between == ':' and v36_english(a) != v36_english(b) and (v36_hebrew(a) or v36_hebrew(b)):
            found.append((s1, a if v36_english(a) else b))
    return found


# Android LanguageCoverageTest `noTranslationHelperBypassesTheCatalog` in Swift: `func tr(_ en: String, _ he: String) -> String
# { hebrew ? he : en }` showed English to Spanish, Arabic, Hindi and Dutch players although their rows existed.
V36_BYPASS_HELPER = re.compile(r'func\s+\w+\s*\([^)]*\)\s*->\s*String\s*\{\s*(return\s+)?!?[\w.]+\s*\?\s*\w+\s*:\s*(en|english)\s*\}')
# Android `noTextIsReadThroughAContextWithoutTheAppLanguage`: on iOS a text read through the bundle's localisation follows the
# device's language list, not the app language MPText follows.
V36_DEVICE_LANGUAGE_TEXT = re.compile(r'\b(NSLocalizedString\s*\(|String\s*\(\s*localized\s*:|LocalizedStringResource\s*\(|'
                                      r'Bundle\s*\.\s*main\s*\.\s*localizedString\s*\()')


def check_screens_v36(android, sources):
    """The v36 screens round against Android 0a88c47: the round's numbers (PongTextInk, NicknameLayout, PongHudLines, PongButton,
    PongSpacing, PongContrast, PortraitCleanup, the result heading, the duel pause), the iOS rules of its flows (friendly exit,
    the host's question, closedByHost, the app-wide level, Flare by default, no house lookalikes, stage rows), every new EN/HE
    text of its screens, and Android LanguageCoverageTest as static checks of the Swift sources."""
    compared = 0
    kt = lambda rel: v36_game_blob(android, KT + rel)  # Android at 0a88c47 (V36_GAME_COMMIT == CATALOG_COMMIT)
    screens = read('MultiPong/MPScreensV36.swift')
    controller = read('MultiPong/MPController.swift')
    rooms = read('MultiPong/ModernPongRooms.swift')
    view = read('MultiPong/ModernPongView.swift')
    preferences = read('MultiPong/MPPreferences.swift')
    result = read('MultiPong/MPXResult.swift')
    selector = read('MultiPong/MPXControlSelector.swift')
    journey = read('MultiPong/MPXJourney.swift')
    teams = read('MultiPong/MPXTeams.swift')
    ui = read('MultiPong/MPXUI.swift')
    nickname, fit = v36_block(screens, 'enum MPNicknameLayout {'), v36_block(screens, 'enum MPButtonFit {')
    cleanup = v36_block(screens, 'enum MPPortraitCleanup {')
    # The strip step (2026-12-07) moved the catalog to the round's final commit, and the 13 December feedback (store setup round 2)
    # to 0e834a7; the screens' rules stay those of 0a88c47.
    check(V36_GAME_COMMIT == '0a88c47df1e75fa5f66e1afc92d6ea7b4a34dc66' and CATALOG_COMMIT == FEEDBACK_COMMIT,
          'the v36 screens and game checks read other Android commits than 0a88c47 and the catalog\'s 0e834a7')
    # ---- numbers ----
    numbers = [
        (kt('PongHudLines.kt'), r'const val TITLE_SCALE = ([.\d]+)f', screens, r'static let titleScale: CGFloat = ([.\d]+)'),
        (kt('cross/CrossJourneyActivity.kt'), r'PongHudLines\.build\(parts,if\(p==null\)0 else dp\((\d+)\)\)', screens, r'static let practiceGap: CGFloat = (\d+)'),
        (kt('PongButton.kt'), r'const val FIT_GAP_DP=([.\d]+)f', fit, r'static let gap: CGFloat = ([.\d]+)'),
        (kt('PongButton.kt'), r'const val FIT_SMALLEST=([.\d]+)f', fit, r'static let smallest: CGFloat = ([.\d]+)'),
        (kt('PongSpacing.kt'), r'const val DIALOG_BUTTON_DP = (\d+)', view, r'static let dialogButton: CGFloat = (\d+)'),
        (kt('multiplayer/NicknameRow.kt'), r'NicknameLayout\.beside\(w\.toFloat\(\), widest, px\((\d+)f\)', nickname, r'static let arrowBeside: CGFloat = (\d+)'),
        (kt('multiplayer/NicknameRow.kt'), r'val arrowW = if \(beside\) px\(\d+f\) else px\((\d+)f\)', nickname, r'static let arrowBelow: CGFloat = (\d+)'),
        (kt('multiplayer/NicknameRow.kt'), r'NicknameLayout\.beside\(w\.toFloat\(\), widest, px\(\d+f\)\.toFloat\(\), px\((\d+)f\)', nickname, r'static let gap: CGFloat = (\d+)'),
        (kt('PortraitCleanup.kt'), r'threshold: Int = (\d+)', cleanup, r'threshold: Int = (\d+)'),
        (kt('PortraitCleanup.kt'), r'share: Double = ([.\d]+)\)', cleanup, r'share: Double = ([.\d]+)\)'),
        (kt('PongTextInk.kt'), r'fun bodyMiddle\(rows:LongArray,share:Double=([.\d]+)\)', screens, r'static func bodyMiddle\(_ rows: \[Int64\], share: Double = ([.\d]+)\)'),
        (kt('cross/CrossJourneyActivity.kt'), r'internal const val TEAM_LINK=0x([0-9a-f]+)\.toInt\(\)', screens, r'static let teamLink: UInt32 = 0x([0-9a-f_]+)'),
        (kt('cross/CrossJourneyActivity.kt'), r'internal const val TEAM_LINK_CHIP=0x([0-9a-f]+)\.toInt\(\)', screens, r'static let teamLinkChip: UInt32 = 0x([0-9a-f_]+)'),
        (kt('MatchResultDialog.kt'), r'text\(title, if\(wide\)22f else 26f, 0x([0-9a-f]+)\.toInt\(\), true\)', result, r'static let headingBase: UInt32 = 0x([0-9a-f]+)'),
        (kt('MatchResultDialog.kt'), r'LinearGradient\(0f, 0f, 0f, l\.height\.toFloat\(\), 0x([0-9a-f]+)\.toInt\(\)', result, r'static let headingTop: UInt32 = 0x([0-9a-f]+)'),
        (kt('MatchResultDialog.kt'), r'LinearGradient\(0f, 0f, 0f, l\.height\.toFloat\(\), 0x[0-9a-f]+\.toInt\(\), 0x([0-9a-f]+)\.toInt\(\)', result,
         r'static let headingBottom: UInt32 = 0x([0-9a-f]+)'),
        (kt('multiplayer/PrivateMatchActivity.kt'), r'private const val DUEL_PAUSE_MS=(\d+)L', controller, r'static let duelPause: Int64 = (\d+)'),
    ]
    for kotlin_source, kotlin, swift_source, swift in numbers:
        a, b = re.search(kotlin, kotlin_source), re.search(swift, swift_source)
        values = [v.replace('_', '').lower() for v in (a.group(1) if a else '?', b.group(1) if b else '!')]
        same = a is not None and b is not None and (values[0] == values[1] or (re.fullmatch(r'[.\d]+', values[0]) and re.fullmatch(r'[.\d]+', values[1])
                                                                                  and number(values[0]) == number(values[1])))
        check(same, f'v36 screens: Android {kotlin[:50]!r} = {values[0]}, iOS {swift[:50]!r} = {values[1]}')
        compared += 1
    # ---- flows (the iOS side of the round's Android rules) ----
    flows = [
        # 84008a8 / 8e3778b PlayActivity.leaveFriendly: a guest's Cancel or Finish only leaves, without the repository; the host
        # is asked when closing ends the game for another person; the others are told the host closed it (not for an expiry).
        (kt('multiplayer/PlayActivity.kt'), 'if(PongRules.friendlyExit(s,repo.uid)==FriendlyExit.LEAVE){', controller,
         'if MPRules.friendlyExit(s, actor: repo.uid) == .leave { leaveAsGuest(s); return }'),
        (kt('multiplayer/PlayActivity.kt'), 'detach();book.closed(saved);roomCode=null;room=null;lastRoomPaint=null;section=null', controller,
         'closing = true; closeObservers()\n        preferences.closed(s)'),
        (kt('multiplayer/PlayActivity.kt'), 'home();refreshRooms(false);return', controller, 'Task { [weak self] in try? await self?.refreshRooms() }'),
        (kt('multiplayer/PlayActivity.kt'), 'if(!confirmed&&PongRules.confirmsFriendlyClose(s,repo.uid)){confirmCloseFriendly(s);return}', controller,
         'if !confirmed && MPRules.confirmsFriendlyClose(s, actor: repo.uid) {'),
        (kt('multiplayer/PlayActivity.kt'), 'PongRules.closedByHost(', controller, 'MPRules.closedByHost(last, uid: repo.uid, expired: wasExpired)'),
        (kt('multiplayer/PlayActivity.kt'), 'PongRules.picturedCharacters(', rooms, 'MPRules.picturedCharacters(s)'),
        (kt('multiplayer/PlayActivity.kt'), 'PongRules.friendlyHouseRoster(', controller, 'MPRules.friendlyHouseRoster(s, saved:'),
        (kt('multiplayer/PlayActivity.kt'), 'EliminationStages.rows(', controller, 'MPEliminationStages.rows(table, live: stageLive[table.id], duel: duel'),
        (kt('multiplayer/PlayActivity.kt'), 'EliminationStages.checkpoint(', controller, 'self.stageLive[id] = MPEliminationStages.checkpoint(w)'),
        # 5685cc7 PrivateMatchActivity: the table's last message stays before the final duel; never "Saving result…" over it.
        (kt('multiplayer/PrivateMatchActivity.kt'), 'val wait=if(tableFinishedAt==0L)0L else tableFinishedAt+DUEL_PAUSE_MS-android.os.SystemClock.elapsedRealtime()',
         controller, 'let wait = tableFinishedAt == 0 ? 0 : tableFinishedAt + MPController.duelPause - MPController.uptime'),
        (kt('multiplayer/PrivateMatchActivity.kt'), 'duelNext=m.goal==MatchGoal.WIN&&m.players.size>2&&s.gameMode==GameMode.ELIMINATION)', controller,
         'duelNext: m.goal == .win && m.players.count > 2 && s.gameMode == .elimination)'),
        (kt('multiplayer/PrivateMatchActivity.kt'), 'finalDuel=PongRules.isDuel(m)&&!PongRules.spectatedDuel(s,m,repository.uid))', controller,
         'finalDuel: MPRules.isDuel(m) && !watching)'),
        # 4792d6a: the classic link's version mismatch is told in the player's language (iOS MPMatchLink sends it as .configuration).
        (kt('multiplayer/MatchLink.kt'), 'message("This match needs the same app version on both phones.")', controller,
         '{ [weak self] in self?.classicLinkIssue($0) }'),
        # 0b03418: one app-wide control difficulty, Starter by default; every selector shows and writes it.
        (kt('multiplayer/ControlChoice.kt'), 'fun stored(', preferences, 'return MPLevel.control(MPControlChoice.stored(saved))'),
        (kt('ControlSelectorUi.kt'), 'ControlChoice.explanation(', selector, 'Text(MPControlChoice.explanation(value)).font(.system(size: helpSize))'),
        (kt('cross/CrossJourneyActivity.kt'), 'CrossPractice.restore(', journey, 'CrossPractice.restore(w, control: level)'),
        (kt('cross/CrossActivity.kt'), 'private fun myCharacter() = com.appsbybros.minik.pingpong.ProfileAvatar.character(', controller,
         'var myCharacter: String { MPProfileAvatar.character(identity?.characterId) }'),
        (kt('cross/CrossActivity.kt'), 'private fun opponents(count: Int): List<String> {', controller, 'CrossHouse.opponents(saved: preferences.crossOpponentsSaved, me: myCharacter,'),
        (kt('multiplayer/PrivateMatchActivity.kt'), 'identity.characterId.ifBlank {com.appsbybros.minik.pingpong.ProfileAvatar.DEFAULT}', controller,
         'scene.localCharacterId = character ?? MPProfileAvatar.character(identity?.characterId)'),
        (kt('TournamentTableCard.kt'), 'p.identity.characterId.ifBlank{ProfileAvatar.DEFAULT}', rooms, '(!own.isEmpty ? own : MPProfileAvatar.defaultCharacter)'),
        # 21237ac: the online team room ends on every phone with the result card.
        (kt('cross/CrossOnlineTeamsActivity.kt'), 'TeamRoomEnd.resultDue(r.phase,r.result,endSeenAt,', teams, 'CrossTeamRoomEnd.resultDue('),
        (kt('cross/CrossOnlineTeamsActivity.kt'), 'else if(TeamRoomEnd.leavesAtOnce(link!!.phase))leaveFinished()', teams, 'CrossTeamRoomEnd.leavesAtOnce('),
        # ef36941 / 4c4a339: team names and names inside sentences.
        (kt('cross/CrossOnlineTeamsActivity.kt'), 'CrossText.teamName(', teams, 'CrossText.teamName('),
        (kt('multiplayer/PlayActivity.kt'), 'MatchText.inText(', rooms, 'MPMatchText.inText('),
        (kt('TeamVictoryView.kt'), 'contentDescription=com.appsbybros.minik.localization.AppText.t("Your teammates celebrate together"', ui,
         '.accessibilityLabel(MPText.t("Your teammates celebrate together", "חברי הקבוצה חוגגים יחד", MPText.language == "he"))'),
    ]
    for kotlin_source, kotlin, swift_source, swift in flows:
        check(kotlin in kotlin_source, f'v36 screens: Android changed: {kotlin[:70]}')
        check(swift in swift_source, f'v36 screens: iOS lacks the Android rule: {swift[:70]}')
        compared += 1
    # No Miniko fallback is left where Android now pictures Flare (ProfileAvatar.DEFAULT).
    for name, source in (('MPController.swift', controller), ('ModernPongRooms.swift', rooms), ('ModernPongView.swift', view), ('MPXJourney.swift', journey),
                         ('MPXTeams.swift', teams)):
        check('?? "miniko"' not in source and ': "miniko")' not in source, f'v36 screens: {name} still falls back to Miniko')
    # ---- the round's new EN/HE texts of the screens ----
    texts = set()
    for rel in V36_SCREENS_FILES:
        result_diff = subprocess.run(['git', '-C', str(android), 'diff', V36_SCREENS_BASE, V36_GAME_COMMIT, '--', KT + rel], capture_output=True)
        if result_diff.returncode != 0:
            raise OSError(f'git diff of {rel} failed')
        lines = result_diff.stdout.decode('utf-8').splitlines()
        added = '\n'.join(l[1:] for l in lines if l.startswith('+') and not l.startswith('+++'))
        removed = '\n'.join(l[1:] for l in lines if l.startswith('-') and not l.startswith('---'))
        old = set(kotlin_pairs(removed)) | set(kotlin_pairs(removed, r'AppText\.t\('))
        texts |= (set(kotlin_pairs(added)) | set(kotlin_pairs(added, r'AppText\.t\('))) - old
    check(len(texts) >= 15, f'v36 screens: only {len(texts)} new Android screen texts found')
    for en, he in sorted(texts):
        if en in V36_SCREENS_TEXTS_ELSEWHERE:
            check(V36_SCREENS_TEXTS_ELSEWHERE[en] in sources + read('MultiPong/MPTextCatalog.swift'), f'v36 screens: {en[:50]!r} is not shown')
        else:
            check(has_pair(sources, en, he), f'v36 screens: MultiPong lacks the Android text {en[:60]!r}')
        compared += 1
    # ---- Android LanguageCoverageTest, on the Swift sources ----
    catalog_rows = {r[1]: r[2] for r in swift_rows(read('MultiPong/MPTextCatalog.swift'))}
    ios_rows = dict(ios_only_rows(read('MultiPong/MPTextIOS.swift')))
    android_templates = template_patterns(list(catalog_rows), True)
    ios_templates = template_patterns(list(ios_rows), False)
    found = []
    for path in sorted((ROOT / 'MultiPong').glob('*.swift')):
        if path.name in V36_PAIR_FILES_SKIPPED:
            continue
        text = path.read_text(encoding='utf-8')
        for offset, english in v36_en_he_pairs(text):
            # As Android's test: FamilyMessages.text is translated by the shared Minik family catalog.
            if re.search(r'FamilyMessages\.text\(\s*$', text[max(0, offset - 80):offset]):
                continue
            found.append((path.name, text.count('\n', 0, offset) + 1, english))
    for name, line, english in found:
        if english in SIMPLE_ONLY or english in KEPT_ENGLISH:
            continue
        check(shown_translation(english, catalog_rows, ios_rows, android_templates, ios_templates) is not None,
              f'{name}:{line}: {english[:60]!r} shows in English to Spanish, Arabic, Hindi and Dutch players')
        compared += 1
    # The scan itself still sees the app's texts (a broken scanner would pass silently).
    check(len(found) > 500, f'the EN/HE scan found only {len(found)} pairs')
    check(any(e == 'Tap another court to serve.' for _, _, e in found) and any(e == 'You reached the final!' for _, _, e in found),
          'the EN/HE scan misses known texts')
    check([e for _, e in v36_en_he_pairs('let x = tr("Hi \\(name), \\"quoted\\"", "שלום \\(name)") // tr("no", "לא")\nlet y = he ? "כן" : "Yes"\n')] ==
          ['Hi \x01, "quoted"', 'Yes'], 'the EN/HE scanner misreads Swift strings')
    # No translation helper bypasses MPText, and no call site picks between a Hebrew and an English literal.
    for path in sorted((ROOT / 'MultiPong').glob('*.swift')):
        if path.name in V36_PAIR_FILES_SKIPPED or path.name == 'MPXResult.swift':
            continue
        text = path.read_text(encoding='utf-8')
        for m in V36_BYPASS_HELPER.finditer(text):
            check(False, f'{path.name}:{text.count(chr(10), 0, m.start()) + 1}: use MPText.t(en, he, hebrew) in {m.group(0)[:60]!r}')
        spans = v36_literal_spans(text)
        for (s1, e1, a), (s2, e2, b) in zip(spans, spans[1:]):
            if text[e1:s2].strip() == ':' and v36_english(a) != v36_english(b) and (v36_hebrew(a) or v36_hebrew(b)):
                check(False, f'{path.name}:{text.count(chr(10), 0, s1) + 1}: a Hebrew/English literal choice {a[:30]!r} / {b[:30]!r}')
        for m in V36_DEVICE_LANGUAGE_TEXT.finditer(text):
            check(False, f'{path.name}:{text.count(chr(10), 0, m.start()) + 1}: {m.group(0)!r} follows the device language, not MPText')
        compared += 1
    check(V36_BYPASS_HELPER.search('    func tr(_ en: String, _ h: String) -> String { he ? h : en }') is not None, 'the bypass pattern misses the old helper')
    check(V36_BYPASS_HELPER.search('    func tr(_ en: String, _ he: String) -> String { MPText.t(en, he, hebrew) }') is None, 'the bypass pattern flags MPText')
    check(V36_DEVICE_LANGUAGE_TEXT.search('Text(String(localized: "More below"))') and V36_DEVICE_LANGUAGE_TEXT.search('NSLocalizedString("Pause", comment: "")')
          and not V36_DEVICE_LANGUAGE_TEXT.search('MPText.t("Pause", "השהיה", he)'), 'the device-language pattern misreads')
    # The four control levels have four different names in every language (Arabic and Hindi used one word for two of them).
    levels = ['Beginner', 'Starter', 'Standard', 'Pro']
    check(all(l in catalog_rows for l in levels), 'a control level has no catalog row')
    for column, lang in enumerate(COLUMNS):
        names = [catalog_rows.get(l, [''] * 4)[column] for l in levels]
        check(len(set(names)) == 4, f'the control levels share a name in {lang}: {names}')
    hebrew_titles = re.findall(r'case \.\w+: return MPText\.t\("(?:Starter|Standard|Pro)", "([^"]+)", he\)|default: return MPText\.t\("Beginner", "([^"]+)", he\)',
                               read('MultiPong/MPKnockout.swift'))
    check(len({a or b for a, b in hebrew_titles}) == 4, f'the Hebrew control levels are not four names: {hebrew_titles}')
    compared += len(COLUMNS) + 1
    # MPTextIOS keeps only texts Android leaves in English (the v36 rows went with their texts).
    for key in ('Move into reach, then tap or swipe early to aim. Starter gives you a longer return window.', 'Ball hit the net', "Your team's point"):
        check(key not in ios_rows, f'MPTextIOS still has the replaced row {key[:40]!r}')
    check(all(k in ios_rows for k in TEMPLATE_LEAKS), 'a TEMPLATE_LEAKS key is no longer an MPTextIOS row')
    return compared


# The v36 round's final Android commit (2026-12-07, the strip step: 5d4719b landscape strip, df0d02f online remote hits and result
# card, 7a00c49 camera smoothness, table occlusion and guide fit; 1600b08's code is 7a00c49's).
STRIP_COMMIT = '1600b087eed420b2f78f88e4a48a5ca23a3ba6a5'
# The Android commit the v36 court checks follow: the court round (Android e7fb968, 2039041, 0a88c47, f1ec8ee/86b9e6b and 91541e1:
# the tables, the follow camera, the footwork drag, the rotate choice, the in-game tips and the names on tags and score cards) and
# the strip step after it (the landscape strip, the remote-hit ease, the table occlusion pieces, the camera's eased starts).
COURT_V36_COMMIT = STRIP_COMMIT
COURT_V36_TESTS = 'app/src/test/java/com/appsbybros/minik/pingpong/'


def court_v36_blob(android, rel):
    result = subprocess.run(['git', '-C', str(android), 'show', f'{COURT_V36_COMMIT}:{rel}'], capture_output=True)
    if result.returncode != 0:
        raise OSError(f'{rel} is missing at {COURT_V36_COMMIT[:7]}')
    return result.stdout.decode('utf-8')


def check_court_v36(android, sources):
    """The v36 court round (ported from Android 91541e1, read at COURT_V36_COMMIT, the round's final 1600b08 since the strip step):
    the camera's numbers (CrossFraming, CrossCamera), the courts' numbers
    (CrossCourt, ModernCourt), the footwork drag (FootworkDrag), their rules, the rotate choice and tips (GameView), the names on
    tags, score cards and team names (CrossText, ScoreCardNames, MatchText), the start race (PongModels), every EN/HE text of
    GameView, and every test of the round's Android test files as an iOS test."""
    compared = 0
    kt = lambda rel: court_v36_blob(android, KT + rel)
    framing_kt, camera_kt, court_kt = kt('cross/CrossFraming.kt'), kt('cross/CrossCamera.kt'), kt('cross/CrossCourt.kt')
    modern_kt, footwork_kt, game_view_kt = kt('ModernCourt.kt'), kt('FootworkDrag.kt'), kt('GameView.kt')
    framing = read('MultiPong/CrossFraming.swift')
    scene = read('MultiPong/CrossScene.swift')
    classic_scene = read('MultiPong/MPScene.swift')
    choices = read('MultiPong/MPGameChoices.swift')
    # ---- numbers ----
    numbers = [
        (framing_kt, 'CUT_SLACK', framing, 'cutSlack'), (framing_kt, 'EDGE_SPEED', framing, 'edgeSpeed'),
        (framing_kt, 'FOLLOW_ZOOM', framing, 'followZoom'), (framing_kt, 'ASSIST_ZOOM', framing, 'assistZoom'),
        (framing_kt, 'SEE_HIT', framing, 'seeHit'), (framing_kt, 'ZOOM_OUT', framing, 'zoomOut'), (framing_kt, 'ZOOM_IN', framing, 'zoomIn'),
        (framing_kt, 'PAN', framing, 'pan'), (framing_kt, 'ZOOM_HOLD', framing, 'zoomHold'), (framing_kt, 'ZOOM_DEADBAND', framing, 'zoomDeadband'),
        (framing_kt, 'GLIDE_IN', framing, 'glideIn'), (framing_kt, 'GLIDE_OUT', framing, 'glideOut'), (framing_kt, 'GLIDE_PAN', framing, 'glidePan'),
        (framing_kt, 'GLIDE_QUICK', framing, 'glideQuick'), (framing_kt, 'DEPTH', framing, 'depth'),
        (framing_kt, 'PORTRAIT_TILT', framing, 'portraitTilt'), (framing_kt, 'LANDSCAPE_TILT', framing, 'landscapeTilt'),
        # Android 7a00c49 removed TWO_LANDSCAPE_FOLLOW_TILT (landscape follow at rest frames the whole table).
        (framing_kt, 'TWO_LANDSCAPE_TILT', framing, 'twoLandscapeTilt'),
        (camera_kt, 'ZOOM_OUT_STEP', framing, 'zoomOutStep'),
        (footwork_kt, 'MAX_GAIN', framing, 'maxGain'), (footwork_kt, 'EDGE_DP', framing, 'edgeInset'),
        (court_kt, 'NEAR_BODY_SHOWN', scene, 'nearBodyShown'), (court_kt, 'FAR_LEGS', scene, 'farLegs'),
        (court_kt, 'FAR_LEGS_MINIK', scene, 'farLegsMinik'), (court_kt, 'FAR_CLEAR', scene, 'farClear'),
        (court_kt, 'ASSIST_IN', scene, 'assistIn'), (court_kt, 'ASSIST_OUT', scene, 'assistOut'),
        (court_kt, 'PLAYER_LATERAL', scene, 'playerLateral'), (court_kt, 'TWO_WIDENING_PORTRAIT', scene, 'twoWideningPortrait'),
        (court_kt, 'TWO_WIDENING_LANDSCAPE', scene, 'twoWideningLandscape'),
        (modern_kt, 'PORTRAIT_WIDENING', classic_scene, 'portraitWidening'), (modern_kt, 'LANDSCAPE_GROWTH', classic_scene, 'landscapeGrowth'),
        (modern_kt, 'HAND_SIDE', classic_scene, 'handSide'), (modern_kt, 'HAND_BAND', classic_scene, 'handBand'),
        (game_view_kt, 'MAX_EACH', choices, 'maxEach'),
    ]
    for kotlin, kotlin_name, swift, swift_name in numbers:
        a = re.search(r'\bconst val ' + kotlin_name + r'\s*=\s*(-?[.\d]+)f?\b', kotlin)
        b = re.search(r'\b' + swift_name + r'\s*=\s*(-?[.\d]+)', swift)
        check(a is not None and b is not None and abs(number(a.group(1)) - number(b.group(1))) < 1e-9,
              f'v36 court: {kotlin_name} is {a and a.group(1)} on Android, {swift_name} {b and b.group(1)} on iOS')
        compared += 1
    check('const val HOME_FRAMING = true' in court_kt and 'static let homeFraming = true' in scene, 'v36 court: HOME_FRAMING differs')
    compared += 1
    # ---- rules ----
    rules = [
        # The follow camera's edge speed (2039041) and the score-card names (91541e1).
        (framing_kt, 'val step = EDGE_SPEED * dt.coerceIn(0.0, .1) / zoom', framing, 'let step = edgeSpeed * min(0.1, max(0, dt)) / zoom'),
        (kt('cross/ScoreCardNames.kt'), 'while (size > smallest && !fits(size)) size = maxOf(smallest, size - step)', framing,
         'while size > smallest && !fits(size) { size = max(smallest, size - step) }'),
        (court_kt, 'ScoreCardNames.size(13f, 10f)', scene, 'CrossScoreCardNames.size(13, 10)'),
        # The footwork drag (0a88c47): one drag reaches the whole range, never faster than MAX_GAIN times the finger.
        (footwork_kt, 'return (anchor + moved * if (moved < 0) toLeft else toRight).coerceIn(low, high)', framing,
         'return min(high, max(low, anchor + moved * (moved < 0 ? toLeft : toRight)))'),
        (footwork_kt, 'room <= 1.0 -> MAX_GAIN', framing, 'if room <= 1 { return maxGain }'),
        (footwork_kt, 'else -> min(MAX_GAIN, max(1.0, need / room))', framing, 'return min(maxGain, max(1, need / room))'),
        (court_kt, 'receptionCamera.base(PointF(width-edge,0f)).x', scene, 'courtCamera.base(CGPoint(x: width - edge, y: 0)).x'),
        # The learners' drag (0b03418, e7fb968): Starter and Standard move on their own side too; Pro never drags.
        (court_kt, 'val ownSide=engine.localSeat?.let{seat->g.owner(world(event.x,event.y))?.let{it==seat}!=false}==true', scene,
         'let ownSide = engine.localSeat.map { seat in g.owner(world(Double(p.x), Double(p.y))).map { $0 == seat } ?? true } ?? false'),
        (court_kt, 'practiceDrag=(engine.tapTargets || engine.control==CrossControl.BEGINNER) && engine.control!=CrossControl.PRO && !(engine.receivingSet && startsOnBall) &&',
         scene, 'practiceDrag = (engine.tapTargets || engine.control == .beginner) && engine.control != .pro && !(engine.receivingSet && startsOnBall) && !serving'),
        # Strip step (Android df0d02f): a network player's drawn walk is smoothed (`shownLateral`, drawing only).
        (court_kt, 'val u=if(seat==viewSeat)local.u.coerceIn(-CrossGeometry.STRIKE_HALF,engine.localFootworkRight)else (shownLateral[seat]?:local.u).coerceIn(-PLAYER_LATERAL,PLAYER_LATERAL)',
         scene, 'let u = seat == viewSeat ? local.u.mpClamp(-CrossGeometry.strikeHalf, engine.localFootworkRight) : (shownLateral[seat] ?? local.u).mpClamp(-CrossScene.playerLateral, CrossScene.playerLateral)'),
        # The foreground plants under every player and ball (2039041) stand in front of the players since Android 0e834a7
        # (check_feedback_1213).
        # The classic court (e7fb968, 0a88c47): landscape growth, portrait widening, the racket hand by the footwork, the zoom pivot.
        (modern_kt, 'minOf(fittedScale*LANDSCAPE_GROWTH,(h-10*d)/(254f+foot)).coerceAtLeast(fittedScale)', classic_scene,
         'max(fitted, min(fitted * MPScene.landscapeGrowth, (h - 10) / (254 + foot)))'),
        (modern_kt, 'minOf(scale*if(wide)1.85f else PORTRAIT_WIDENING,(w-32*d)/941f).coerceAtLeast(scale)', classic_scene,
         'max(worldScale, min(worldScale * (wide ? 1.85 : MPScene.portraitWidening), (w - 32) / 941))'),
        (modern_kt, 'unit=754f*scale', classic_scene, 'unit = 754 * worldScale'),
        (modern_kt, 'private fun handAt(x:Double)=when{x<HAND_SIDE-HAND_BAND->true;x>HAND_SIDE+HAND_BAND->false;else->playerMirror}', classic_scene,
         'if x < MPScene.handSide - MPScene.handBand { return true }\n        if x > MPScene.handSide + MPScene.handBand { return false }'),
        (kt('ReceptionCamera.kt'), 'x=pivotX;y=height*.62f', scene, 'x = pivotX ?? width * 0.5; y = height * 0.62'),
        # The rotate choice and the tips (e7fb968, 2039041, 0a88c47). iOS honours the choice on iPhone (Android: under 600 dp).
        (game_view_kt, 'fun honoured(c: Context) = screenSmallestDp(c) in 1 until 600', choices,
         'static var honoured: Bool { UIDevice.current.userInterfaceIdiom == .phone }'),
        (game_view_kt, 'fun menu(a: Activity) { a.requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_PORTRAIT }', choices, 'if games <= 0 { return .portrait }'),
        (game_view_kt, 'val next = if (landscape(a)) PORTRAIT else LANDSCAPE', choices, 'MPPreferences().gameOrientation = isLandscape ? portrait : landscape'),
        (game_view_kt, 'if (tip == Tip.LANDSCAPE && (landscape || !rotateButton)) continue', choices, 'if tip == .landscape && (landscape || !rotateButton) { continue }'),
        (game_view_kt, 'if (tip == Tip.CAMERA && !cameraButton) continue', choices, 'if tip == .camera && !cameraButton { continue }'),
        (game_view_kt, 'if (tip == Tip.ASSIST && assistOn) continue', choices, 'if tip == .assist && assistOn { continue }'),
        # Names (f1ec8ee, 86b9e6b, 91541e1) and the status separators (0a88c47).
        (kt('cross/CrossText.kt'), "private fun keepWithNext(and: String) = if (and.endsWith(' ')) and.dropLast(1) + NO_BREAK else and + '\\u2060'",
         read('MultiPong/CrossText.swift'), r'and.hasSuffix(" ") ? String(and.dropLast()) + "\u{00A0}" : and + "\u{2060}"'),
        (kt('cross/CrossText.kt'), "FSI + name.replace(' ', NO_BREAK) + PDI", read('MultiPong/CrossText.swift'),
         r'"\u{2068}" + name.replacingOccurrences(of: " ", with: "\u{00A0}") + "\u{2069}"'),
        (kt('multiplayer/MatchText.kt'), r'fun separated(text:String)=text.replace(" · ","\u00A0· ")', read('MultiPong/MPKnockout.swift'),
         r'static func separated(_ text: String) -> String { text.replacingOccurrences(of: " · ", with: "\u{00A0}· ") }'),
        (kt('cross/CrossTutorial.kt'), r'(change it in Settings\u00A0⚙)', read('MultiPong/CrossTutorial.swift'), r'(change it in Settings\u{00A0}⚙)'),
        (kt('cross/CrossTutorial.kt'), r'(אפשר לשנות בהגדרות\u00A0⚙)', read('MultiPong/CrossTutorial.swift'), r'(אפשר לשנות בהגדרות\u{00A0}⚙)'),
        # Both phones start one match together (f1ec8ee): a fresh copy that is already playing is no error.
        (kt('multiplayer/PongModels.kt'), 'fun startSuperseded(fresh:Session?,uid:String)=fresh!=null&&fresh.matches.values.any {(it.contains(uid)||spectatedDuel(fresh,it,uid))&&it.phase==MatchPhase.PLAYING}',
         read('MultiPong/MPMultiplayerModels.swift'), 'fresh.matches.values.contains { ($0.contains(uid) || spectatedDuel(fresh, $0, uid: uid)) && $0.phase == .playing }'),
    ]
    for kotlin, kotlin_rule, swift, swift_rule in rules:
        check(kotlin_rule in kotlin, f'v36 court: Android {COURT_V36_COMMIT[:7]} no longer has: {kotlin_rule[:90]}')
        check(swift_rule in swift, f'v36 court: iOS lacks the Android rule: {kotlin_rule[:90]}')
        compared += 1
    # ---- texts: every EN/HE pair of GameView (camera, rotate, tips) ----
    pairs = kotlin_pairs(game_view_kt, r'\bViewText\.t\(') + kotlin_pairs(game_view_kt, r'\b(?:LANDSCAPE|CAMERA|ASSIST|SOUND)\(')
    check(len(pairs) >= 10, f'v36 court: only {len(pairs)} GameView texts found')
    for en, he in pairs:
        check(has_pair(choices, en, he) or (swift_literal(en) in choices and swift_literal(he) in choices),
              f'v36 court: GameView text not on iOS: {en[:60]!r}')
        check(court_v36_not_ios_row(en), f'v36 court: {en[:40]!r} is an iOS-only row (Android has it)')
        compared += 1
    # ---- tests: every Android test of the round is an iOS test (Kotlin `name` -> Swift `testName`) ----
    tests = {
        'cross/CrossFramingTest.kt': 'Tests/MultiPongTests/CrossFramingTests.swift',
        'FootworkDragTest.kt': 'Tests/MultiPongTests/FootworkDragTests.swift',
        'GameTipsTest.kt': 'Tests/MultiPongTests/GameTipsTests.swift',
        'multiplayer/MatchTextTest.kt': 'Tests/MultiPongTests/MatchTextTests.swift',
        'multiplayer/LobbyStartRaceTest.kt': 'Tests/MultiPongTests/LobbyStartRaceTests.swift',
        'cross/TeamNameTest.kt': 'Tests/MultiPongTests/TeamNameTests.swift',
        'multiplayer/FriendlyExitV36Test.kt': 'Tests/MultiPongTests/FriendlyExitV36Tests.swift',
    }
    for kotlin_test, swift_test in tests.items():
        names = re.findall(r'@Test\s+fun\s+`?([A-Za-z0-9_]+)', court_v36_blob(android, COURT_V36_TESTS + kotlin_test))
        swift = read(swift_test)
        check(names, f'v36 court: no tests in Android {kotlin_test}')
        for name in names:
            check('func test' + name[0].upper() + name[1:] + '(' in swift, f'v36 court: Android test {name} is not in {swift_test}')
            compared += 1
    return compared


def check_strip_v36(android, sources):
    """The v36 strip step (2026-12-07) against Android 1600b08: the numbers and rules of the landscape strip (5d4719b: LandscapeStrip,
    MatchSceneLayout, the strip's score cells, the classic court's strip plan), of the online merge (df0d02f: RemoteHitEase, the
    drawn ball's contact line and walk, ResultCard, "Final duel in progress") and of the camera merge (7a00c49: the camera's eased
    starts and frame steps, TableOcclusion, GuideFit, the point line), the round's new EN/HE texts and their catalog rows, and every
    test of the step's Android test files as an iOS test."""
    compared = 0
    kt = lambda rel: court_v36_blob(android, KT + rel)  # Android at 1600b08 (COURT_V36_COMMIT == STRIP_COMMIT)
    check(COURT_V36_COMMIT == STRIP_COMMIT, 'the strip step reads another Android commit than the court checks')
    strip_kt, layout_kt, game_view_kt = kt('LandscapeStrip.kt'), kt('MatchSceneLayout.kt'), kt('GameView.kt')
    ease_kt, court_kt, modern_kt = kt('RemoteHitEase.kt'), kt('cross/CrossCourt.kt'), kt('ModernCourt.kt')
    framing_kt, occlusion_kt, guide_kt = kt('cross/CrossFraming.kt'), kt('cross/TableOcclusion.kt'), kt('GuideDialog.kt')
    card_kt, private_kt, text_kt = kt('multiplayer/ResultCard.kt'), kt('multiplayer/PrivateMatchActivity.kt'), kt('cross/CrossText.kt')
    strip, mpx_strip, ease = read('MultiPong/LandscapeStrip.swift'), read('MultiPong/MPXStrip.swift'), read('MultiPong/RemoteHitEase.swift')
    scene, classic_scene, framing = read('MultiPong/CrossScene.swift'), read('MultiPong/MPScene.swift'), read('MultiPong/CrossFraming.swift')
    occlusion, guide, card = read('MultiPong/TableOcclusion.swift'), read('MultiPong/GuideFit.swift'), read('MultiPong/MPResultCard.swift')
    view, cross_text = read('MultiPong/ModernPongView.swift'), read('MultiPong/CrossText.swift')
    # ---- numbers ----
    numbers = [
        (strip_kt, 'STATUS_MIN_SP', strip, 'statusMinimum'), (game_view_kt, 'MIN_DOCK_SP', mpx_strip, 'noticeFloor'),
        (modern_kt, 'STRIP_MIN_DEPTH', classic_scene, 'stripMinDepth'), (modern_kt, 'STRIP_NEAR_SHOWN', classic_scene, 'stripNearShown'),
        (modern_kt, 'CORNER_MIN_DEPTH', classic_scene, 'cornerMinDepth'), (modern_kt, 'NEAR_SHOWN', classic_scene, 'nearShown'),
        (modern_kt, 'FAR_HEAD', classic_scene, 'farHead'),
        (court_kt, 'STRIP_NAME_SP', scene, 'stripNameSize'), (court_kt, 'STRIP_SCORE_SP', scene, 'stripScoreSize'),
        (court_kt, 'STRIP_CELL_GAP', scene, 'stripCellGap'), (court_kt, 'NEAR_BODY_SHOWN_TWO', scene, 'nearBodyShownTwo'),
        (court_kt, 'CONTINUITY_DP', scene, 'continuity'), (court_kt, 'LATERAL_EASE', scene, 'lateralEase'),
        (court_kt, 'LATERAL_SPEED', scene, 'lateralSpeed'), (court_kt, 'MIN_EASE', scene, 'minEase'),
        (modern_kt, 'FAR_LINE', classic_scene, 'farLine'), (modern_kt, 'MIN_EASE', classic_scene, 'minEase'),
        (modern_kt, 'RECON_BLEND', classic_scene, 'reconBlend'),
        (ease_kt, 'APPROACH', ease, 'approach'), (ease_kt, 'HOLD_LIMIT', ease, 'holdLimit'), (ease_kt, 'RELEASE', ease, 'release'),
        (ease_kt, 'SOFT_MAX', ease, 'softMax'), (ease_kt, 'FIRST_WAIT', ease, 'firstWait'),
        (framing_kt, 'STEP_SLACK', framing, 'stepSlack'), (framing_kt, 'TYPICAL_RATE', framing, 'typicalRate'),
        (framing_kt, 'MAX_SPEED', framing, 'maxSpeed'), (framing_kt, 'MAX_ACCEL', framing, 'maxAccel'),
        (guide_kt, 'FROM_SP', guide, 'from'), (guide_kt, 'LEAST_SP', guide, 'least'), (guide_kt, 'STEP_SP', guide, 'step'),
    ]
    for kotlin, kotlin_name, swift, swift_name in numbers:
        a = re.search(r'\bconst val ' + kotlin_name + r'\s*=\s*(-?[.\d]+)f?\b', kotlin)
        b = re.search(r'\b' + swift_name + r'\s*=\s*(-?[.\d]+)', swift)
        check(a is not None and b is not None and abs(number(a.group(1)) - number(b.group(1))) < 1e-9,
              f'v36 strip: {kotlin_name} is {a and a.group(1)} on Android, {swift_name} {b and b.group(1)} on iOS')
        compared += 1
    # ---- rules ----
    rules = [
        # The landscape strip (5d4719b): its boxes, the status that falls back to a hint's short form, the strip's gap, cell and floor.
        (strip_kt, 'fun span(start: Int, w: Int) = if (rtl) Box(width - start - w, top, width - start, bottom) else Box(start, top, start + w, bottom)',
         strip, 'func span(_ start: Int, _ w: Int) -> Box { rtl ? Box(width - start - w, top, width - start, bottom) : Box(start, top, start + w, bottom) }'),
        (strip_kt, 'val inside = hints.keys.filter { text.contains(it) }.sortedByDescending { it.length }', strip,
         'let inside = hints.keys.filter { text.contains($0) }.sorted { $0.count > $1.count }'),
        (strip_kt, 'fun oneParagraph(text: String): String = text.split(\'\\n\').map { it.trim() }.filter { it.isNotEmpty() }.joinToString(" · ")',
         strip, '.filter { !$0.isEmpty }\n            .joined(separator: " \\u{00B7} ")'),
        (layout_kt, 'private const val STRIP_GAP = 6f', mpx_strip, 'static var gap: Int { 6 }'),
        (layout_kt, 'private const val STATUS_FLOOR_SP = 8f', mpx_strip, 'static var statusFloor: Double { 8 }'),
        (game_view_kt, 'MatchSceneLayout.fitInBox(view, text, slot.width(), slot.height(), 15f * sp, MIN_DOCK_SP * sp)', mpx_strip,
         'static let noticeSize = 15.0, noticeFloor = 11.0'),
        (text_kt, 'return com.appsbybros.minik.pingpong.LandscapeStrip.hint(serveHintText(control, duel, he), tr("Your serve", "ההגשה שלכם"))',
         cross_text, 'LandscapeStrip.hint(serveHintText(control, duel: players == 2, hebrew: he), MPText.t("Your serve", "ההגשה שלכם", he))'),
        # The classic court's plan under the strip (5d4719b).
        (modern_kt, 'if (plan != null && plan.scale >= free.scale * .999f) return plan', classic_scene,
         'if let plan, plan.scale >= free.scale * 0.999 { return plan }'),
        (modern_kt, 'return cornerPlan(w, h, keepOuts, STRIP_NEAR_SHOWN, STRIP_MIN_DEPTH, most = free.scale) ?: plan', classic_scene,
         'return cornerPlan(w, h, keepOuts, nearShown: MPScene.stripNearShown, minDepth: MPScene.stripMinDepth, most: free.scale) ?? plan'),
        # The remote hit (df0d02f): the drawn ball's departure share, its release, the expected wait; the result card.
        (ease_kt, 'if (remaining <= step || remaining <= 1e-6) 0.0 else (weight * (1 - step / remaining)).coerceIn(0.0, 1.0)', ease,
         'if remaining <= step || remaining <= 1e-6 { return 0 }\n        return (weight * (1 - step / remaining)).mpClamp(0, 1)'),
        (ease_kt, 'soft * exp((left - soft) / soft)', ease, 'soft * exp((left - soft) / soft)'),
        (ease_kt, 'else -> (1 + cos(PI * shownLeft / window)) / 2', ease, 'return (1 + cos(Double.pi * shownLeft / window)) / 2'),
        (ease_kt, 'return 1 - s * s * (3 - 2 * s)', ease, 'return 1 - s * s * (3 - 2 * s)'),
        (ease_kt, 'fun learn(expected: Double, observed: Double): Double = expected + (observed.coerceIn(0.0, HOLD_LIMIT) - expected) * .3', ease,
         'static func learn(_ expected: Double, _ observed: Double) -> Double { expected + (observed.mpClamp(0, holdLimit) - expected) * 0.3 }'),
        (court_kt, 'const val CONTACT_LINE = CrossGeometry.REACH - .12', scene, 'static let contactLine = CrossGeometry.reach - 0.12'),
        (card_kt, 'val duel = if (PongRules.isDuel(m)) m else PongRules.duelOf(s, table)', card,
         'let duel = MPRules.isDuel(m) ? m : MPRules.duelOf(s, table)'),
        (card_kt, 'fun score(id: String) = if (duel != null && duel.terminal && duel.contains(id)) duel.scoreOf(id) else table.scoreOf(id)', card,
         'if let duel, duel.terminal && duel.contains(id) { return duel.scoreOf(id) }'),
        (card_kt, 'duel.phase == MatchPhase.FINISHED -> duel.winner.takeIf { it.isNotEmpty() }', card,
         'winner = duel.phase == .finished && !duel.winner.isEmpty ? duel.winner : nil'),
        (private_kt, 'card.duelOpen->tr("Final duel in progress","קרב הגמר מתקיים עכשיו")', view,
         'if card.duelOpen { title = t("Final duel in progress", "קרב הגמר מתקיים עכשיו") }'),
        (private_kt, 'card.duelOpen->MatchText.pair(name(d.a),name(d.b))+"\\n"+tr("The result appears here when the duel ends.","התוצאה תופיע כאן בסיום הקרב.")',
         view, 'note = MPMatchText.pair(name(duel.a), name(duel.b)) + "\\n" + t("The result appears here when the duel ends.", "התוצאה תופיע כאן בסיום הקרב.")'),
        # The camera (7a00c49): one drawn frame's step, the eased start and stop, landscape follow at rest = the whole table.
        (framing_kt, 'dt.coerceIn(0.0, min(MAX_STEP, STEP_SLACK * typical.coerceIn(MIN_TYPICAL, MAX_STEP)))', framing,
         'min(max(dt, 0), min(maxStep, stepSlack * min(max(typical, minTypical), maxStep)))'),
        (framing_kt, 'const val MAX_STEP = 1.0 / 30', framing, 'static let maxStep = 1.0 / 30'),
        (framing_kt, 'const val MIN_TYPICAL = 1.0 / 120', framing, 'static let minTypical = 1.0 / 120'),
        (framing_kt, 'if (dt <= 0.0) typical else typical + (min(dt, 2 * typical) - typical) * TYPICAL_RATE', framing,
         'dt <= 0 ? typical : typical + (min(dt, 2 * typical) - typical) * typicalRate'),
        (framing_kt, 'val allowed = minOf(top, carried + accel * step, max(brake, accel * step)) * step', framing,
         'let allowed = min(top, carried + accel * step, max(brake, accel * step)) * step'),
        (framing_kt, 'landscape && players == 2 -> CrossProjection(TWO_LANDSCAPE_TILT, DEPTH)', framing,
         'if landscape && players == 2 { return CrossProjection(tilt: twoLandscapeTilt, depth: depth) }'),
        # The table's occlusion pieces (7a00c49), the guide card's fit and the point line that never breaks.
        (occlusion_kt, 'val k = by / (1f + n1x * n2x + n1y * n2y).coerceAtLeast(.05f)', occlusion, 'let k = by / max(1 + n1.x * n2.x + n1.y * n2.y, 0.05)'),
        (occlusion_kt, 'return if (out.size >= 6) out.toFloatArray() else FloatArray(0)', occlusion, 'return out.count >= 6 ? out : []'),
        (guide_kt, 'while (sp > least + 1e-3f) { if (height(sp) <= room) return sp; sp -= step }', guide,
         'while size > least + 1e-3 {\n            if height(size) <= room { return size }\n            size -= step'),
        (text_kt, 'fun glued(text: String, sign: String) = text.replace(" $sign", "$NO_BREAK$sign")', cross_text,
         'static func glued(_ text: String, _ sign: String) -> String { text.replacingOccurrences(of: " " + sign, with: "\\u{00A0}" + sign) }'),
    ]
    for kotlin, kotlin_rule, swift, swift_rule in rules:
        check(kotlin_rule in kotlin, f'v36 strip: Android {STRIP_COMMIT[:7]} no longer has: {kotlin_rule[:90]}')
        check(swift_rule in swift, f'v36 strip: iOS lacks the Android rule: {kotlin_rule[:90]}')
        compared += 1
    # ---- texts: the step's new EN/HE pairs, on iOS and in Android's catalog (all six languages) ----
    catalog = read('MultiPong/MPTextCatalog.swift')
    texts = [(text_kt, cross_text, 'Your serve', 'ההגשה שלכם'), (private_kt, view, 'Final duel in progress', 'קרב הגמר מתקיים עכשיו'),
             (private_kt, view, 'The result appears here when the duel ends.', 'התוצאה תופיע כאן בסיום הקרב.')]
    for kotlin, swift, en, he in texts:
        check(f'"{en}", "{he}"' in kotlin or f'"{en}","{he}"' in kotlin, f'v36 strip: Android has no pair {en!r}')
        check(f'"{en}", "{he}"' in swift, f'v36 strip: iOS has no pair {en!r}')
        check('(' + swift_literal(en) + ', [' in catalog, f'v36 strip: {en!r} is not a catalog row')
        check(court_v36_not_ios_row(en), f'v36 strip: {en[:40]!r} is an iOS-only row (Android has it)')
        compared += 1
    # ---- tests: every Android test of the step is an iOS test (Kotlin `name` -> Swift `testName`) ----
    tests = {
        'LandscapeStripTest.kt': 'Tests/MultiPongTests/LandscapeStripTests.swift',
        'cross/StripHintsTest.kt': 'Tests/MultiPongTests/StripHintsTests.swift',
        'cross/CrossStanceFramingTest.kt': 'Tests/MultiPongTests/CrossStanceFramingTests.swift',
        'cross/RallyMessagesTest.kt': 'Tests/MultiPongTests/RallyMessagesTests.swift',
        'RemoteHitEaseTest.kt': 'Tests/MultiPongTests/RemoteHitEaseTests.swift',
        'multiplayer/ResultCardTest.kt': 'Tests/MultiPongTests/ResultCardTests.swift',
        'GuideFitTest.kt': 'Tests/MultiPongTests/GuideFitTests.swift',
        'cross/CameraSmoothTest.kt': 'Tests/MultiPongTests/CameraSmoothTests.swift',
        'cross/PointLineTest.kt': 'Tests/MultiPongTests/PointLineTests.swift',
        'cross/TableOcclusionTest.kt': 'Tests/MultiPongTests/TableOcclusionTests.swift',
        'cross/TeamScoringAttributionTest.kt': 'Tests/MultiPongTests/TeamScoringAttributionTests.swift',
    }
    for kotlin_test, swift_test in tests.items():
        names = re.findall(r'@Test\s+fun\s+`?([A-Za-z0-9_]+)', court_v36_blob(android, COURT_V36_TESTS + kotlin_test))
        swift = read(swift_test)
        check(names, f'v36 strip: no tests in Android {kotlin_test}')
        for name in names:
            check('func test' + name[0].upper() + name[1:] + '(' in swift, f'v36 strip: Android test {name} is not in {swift_test}')
            compared += 1
    # The iOS-only camera row is gone with the court round's camera buttons (Android "Whole table" / "Follow camera").
    check('"Fit all players"' not in read('MultiPong/MPTextIOS.swift'), 'v36 strip: MPTextIOS still has "Fit all players"')
    compared += 1
    return compared


def court_v36_not_ios_row(en):
    """True when `en` is not an MPTextIOS row: Android's catalog translates it (cameraV36), so iOS must use that translation."""
    ios = read('MultiPong/MPTextIOS.swift')
    return swift_literal(en) + ', [' not in ios


# ---- the 13 December feedback (store setup round 2, 2026-12-25): Android 0e834a7 ---------------------------------------------

# Android 0e834a7 ports the owner's report Multiplayer_Ping_Pong_Feedback_EN.pdf (sections 1-8). The earlier checks stay pinned to
# dd94c09, 0a88c47 and 1600b08. An English/Hebrew pair that 0e834a7 removed from the files it changed (FEEDBACK_FILES, read at
# FEEDBACK_BASE) is no longer looked for by them (FEEDBACK_SUPERSEDED, see has_pair); check_feedback_1213 compares those files'
# pairs at 0e834a7 with MultiPong/ instead, and the rules of the port.
FEEDBACK_COMMIT = '0e834a74cfa1205c7f5738365ca25789a1c20dde'
FEEDBACK_BASE = '1600b087eed420b2f78f88e4a48a5ca23a3ba6a5'
FEEDBACK_FILES = ('cross/CrossText.kt', 'cross/CrossJourneyActivity.kt', 'cross/CrossOnlineTeamsActivity.kt', 'cross/CrossTeamRoom.kt',
                  'cross/CrossActivity.kt', 'cross/CrossLink.kt', 'multiplayer/Knockout.kt', 'multiplayer/KnockoutBracketView.kt',
                  'multiplayer/PlayActivity.kt', 'MatchResultWords.kt', 'TournamentTableCard.kt', 'TeamLobbyCards.kt', 'BotPicker.kt')
# Pairs those files gained at 0e834a7 that iOS does not show, with the reason.
FEEDBACK_ANDROID_ONLY = {
    # PlayActivity.openRoom's page while a room connects ("Opening…" before): iOS opens a room at once (MPController.enter).
    ('The screen is loading…', 'המסך נטען…'),
}
FEEDBACK_SUPERSEDED = set()


def feedback_blob(android, rel, commit=FEEDBACK_COMMIT):
    result = subprocess.run(['git', '-C', str(android), 'show', f'{commit}:{rel}'], capture_output=True)
    if result.returncode != 0:
        raise OSError(f'{rel} is missing at {commit[:7]}')
    return result.stdout


def feedback_pairs(text):
    pairs = []
    for starter in (r'\btr\(', r'AppText\.t\(', r'\bt\(', r'\bphrase\('):
        pairs += [p for p in kotlin_pairs(text, starter) if p not in pairs]
    return pairs


def feedback_superseded(android):
    """The English/Hebrew pairs of FEEDBACK_FILES at FEEDBACK_BASE that none of them has at FEEDBACK_COMMIT."""
    old, new = set(), set()
    for rel in FEEDBACK_FILES:
        old |= set(feedback_pairs(feedback_blob(android, KT + rel, FEEDBACK_BASE).decode('utf-8')))
        new |= set(feedback_pairs(feedback_blob(android, KT + rel).decode('utf-8')))
    return old - new


def image_size(data):
    """(width, height) of a PNG or an extended (VP8X) WebP file; None for anything else."""
    if data[:8] == bytes([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]):
        return int.from_bytes(data[16:20], 'big'), int.from_bytes(data[20:24], 'big')
    if data[:4] == b'RIFF' and data[8:16] == b'WEBPVP8X':
        return int.from_bytes(data[24:27], 'little') + 1, int.from_bytes(data[27:30], 'little') + 1
    return None


def check_feedback_1213(android, sources):
    """Android 0e834a7 (the owner's report of 13 December 2026) on iOS: every English/Hebrew pair it added to the files it changed,
    Nicknames.shown and its call sites, Coach67's Hebrew name, the winner label by gender, the plants in front of the players
    (from the colour cut-outs), the loading picture, and TournamentTableCard's spacing."""
    compared = 0
    def strict(en, he):
        return re.search(re.escape(swift_literal(en)) + r',\s*' + re.escape(swift_literal(he)), sources) is not None
    for rel in FEEDBACK_FILES:
        before = set(feedback_pairs(feedback_blob(android, KT + rel, FEEDBACK_BASE).decode('utf-8')))
        for en, he in feedback_pairs(feedback_blob(android, KT + rel).decode('utf-8')):
            if (en, he) in before or (en, he) in FEEDBACK_ANDROID_ONLY:
                continue
            check(strict(en, he), f'13 December feedback: MultiPong lacks the Android text of {rel}: {en[:60]!r}')
            compared += 1
    # The pairs 0e834a7 replaced are gone from iOS too.
    for en, he in sorted(FEEDBACK_SUPERSEDED):
        check(not strict(en, he), f'13 December feedback: MultiPong still has the replaced text {en[:60]!r}')
        compared += 1
    kt = lambda rel: feedback_blob(android, KT + rel).decode('utf-8')
    preferences, roster, models = read('MultiPong/MPPreferences.swift'), read('MultiPong/MPRoster.swift'), read('MultiPong/MPMultiplayerModels.swift')
    controller, link, room = read('MultiPong/MPController.swift'), read('MultiPong/CrossLink.swift'), read('MultiPong/CrossTeamRoom.swift')
    teams, view, rooms = read('MultiPong/MPXTeams.swift'), read('MultiPong/ModernPongView.swift'), read('MultiPong/ModernPongRooms.swift')
    result, knockout, bracket = read('MultiPong/MPXResult.swift'), read('MultiPong/MPKnockout.swift'), read('MultiPong/MPKnockoutBracketView.swift')
    scene, classic = read('MultiPong/CrossScene.swift'), read('MultiPong/MPScene.swift')
    nick, bots, words = kt('multiplayer/Nicknames.kt'), kt('multiplayer/BotRoster.kt'), kt('MatchResultWords.kt')
    play, card, layout = kt('multiplayer/PlayActivity.kt'), kt('TournamentTableCard.kt'), kt('MatchSceneLayout.kt')
    rules = [
        # 1. Hebrew nicknames show the Hebrew names: Nicknames.shown, where Android calls it, and Coach67's Hebrew name.
        (nick, 'if(c.hebrewNickname==c.hebrew)continue', preferences, 'for c in MPRoster.all where c.hebrewNickname != c.hebrew {'),
        (nick, 'rest.removePrefix(w).matches(Regex("[1-9][0-9]{0,3}"))', preferences, 'number.range(of: "^[1-9][0-9]{0,3}$", options: .regularExpression) != nil'),
        (nick, 'return c.hebrew+" "+rest', preferences, 'if known { return c.hebrew + " " + rest }'),
        (bots, 'character("coach67","Coach67","המאמן",5,7,7,5,4,7,6,7,heNickname="Coach67")', roster,
         '.init(id: "coach67", english: "Coach67", hebrew: "המאמן", profile: .init(speed: 5, reaction: 7, accuracy: 7, power: 5, agility: 4, characterId: "coach67", forehandSkill: 7, backhandSkill: 6, serveSkill: 7), hebrewNickname: "Coach67")'),
        (bots, 'Nicknames.shown(identity.name)', models, 'else { return MPNames.shown(identity.name) }'),
        (kt('cross/CrossActivity.kt'), 'Nicknames.shown(myName())', controller, 'name: MPNames.shown(myName())'),
        (kt('cross/CrossLink.kt'), 'p?.identity?.name?.let(Nicknames::shown) ?: id', link, 'name: p.map { MPNames.shown($0.identity.name) } ?? id'),
        (kt('cross/CrossTeamRoom.kt'), 'profiles[it]?.name?.let(com.appsbybros.minik.pingpong.multiplayer.Nicknames::shown)', room,
         'let name = profiles[player]?.name { return MPNames.shown(name) }'),
        (kt('TeamLobbyCards.kt'), 'Nicknames.shown', teams, 'Text(MPNames.shown(item.element.1.name))'),
        (play, 'MatchText.inText(Nicknames.shown(currentName()))', view, 'MPMatchText.inText(MPNames.shown(profileName))'),
        # 6. The winner label by gender.
        (words, 'private val femaleHousePlayers = setOf("kyra", "gaya", "mia", "amber", "june")', result,
         'private static let femaleHousePlayers: Set<String> = ["kyra", "gaya", "mia", "amber", "june"]'),
        (words, 'private val maleHousePlayers = setOf("minik", "flare", "miniko", "moshiko", "coach67", "comet")', result,
         'private static let maleHousePlayers: Set<String> = ["minik", "flare", "miniko", "moshiko", "coach67", "comet"]'),
        (words, '"he" -> if (female) "המנצחת: " else if (male) "המנצח: " else "הזוכה: "', result, 'case "he": return female ? "המנצחת: " : male ? "המנצח: " : "הזוכה: "'),
        (words, '"he" -> if (female) "🏆 המנצחת!" else if (male) "🏆 המנצח!" else "🏆 הזוכה!"', result, 'case "he": return female ? "🏆 המנצחת!" : male ? "🏆 המנצח!" : "🏆 הזוכה!"'),
        (kt('multiplayer/Knockout.kt'), 'AppText.t("Tournament finished.","הטורניר הסתיים.",he)+" "+com.appsbybros.minik.pingpong.MatchResultWords.winnerLabel(w.bot?.characterId,he)+w.displayName(he)',
         knockout, 'MPText.t("Tournament finished.", "הטורניר הסתיים.", he) + " " + MPResultWords.winnerLabel(w.bot?.characterId, hebrew: he) + w.name(hebrew: he)'),
        (kt('multiplayer/KnockoutBracketView.kt'), 'MatchResultWords.winnerTitle(winner?.let{session.participants[it]?.bot?.characterId},he)', bracket,
         'MPResultWords.winnerTitle(winner.flatMap { session.participants[$0]?.bot?.characterId }, hebrew: hebrew)'),
        (play, 'MatchResultWords.winnerLabel(champion.bot?.characterId,hebrew)+MatchText.inText(champion.displayName(hebrew))', rooms,
         'MPResultWords.winnerLabel(champion.bot?.characterId, hebrew: he) + MPMatchText.inText(champion.name(hebrew: he))'),
        (play, 'MatchResultWords.winnerLabel(w?.bot?.characterId,hebrew)+MatchText.inText(w?.displayName(hebrew)?:"?")', rooms,
         'MPResultWords.winnerLabel(champion?.bot?.characterId, hebrew: he) + MPMatchText.inText(champion?.name(hebrew: he) ?? "?")'),
        # 4. The plants in front of the players, from the colour cut-outs.
        (kt('cross/CrossCourt.kt'), 'drawNets(canvas);perf?.lap("nets")\n            foreground()\n            drawBall(canvas)', scene, 'foliageCrop.zPosition = 4.5'),
        (kt('ModernCourt.kt'), 'SunsetTerrace.foreground(this,canvas)\n        receptionCamera.begin(canvas)\n        if(!behindFar && !behindNear)drawVisibleBall()', classic,
         'foliageCrop.zPosition = 4.5'),
        (layout, 'R.drawable.cross_sunset_landscape_plants else R.drawable.cross_sunset_portrait_plants', scene, '"mpx_sunset_landscape_plants" : "mpx_sunset_portrait_plants"'),
        (layout, 'R.drawable.cross_sunset_landscape_plants else R.drawable.cross_sunset_portrait_plants', classic, '"mpx_sunset_landscape_plants" : "mpx_sunset_portrait_plants"'),
        # 7. The loading picture over the spinner.
        (play, 'page(tr("Loading…","טוענים…"));loadingArt()', view, 'Image("mpx_loading_action").resizable().scaledToFit()'),
        (play, 'maxHeight=(resources.displayMetrics.heightPixels*.52f).toInt()', view, 'UIScreen.main.bounds.height * 0.52'),
        (play, 'LinearLayout.LayoutParams(dp(48),dp(48)).apply{gravity=Gravity.CENTER;topMargin=dp(24)}', view, '.frame(width: 48, height: 48).padding(.top, 24)'),
        # 8. The tournament table card, spaced on what is drawn.
        (card, 'const val GAP=22', rooms, 'static let gap: CGFloat = 22'),
        (card, 'const val TEXT_GAP=34', rooms, 'static let textGap: CGFloat = 34'),
        (card, 'const val PAD_TOP=26', rooms, 'static let padTop: CGFloat = 26'),
        (card, 'const val PAD_BOTTOM=26', rooms, 'static let padBottom: CGFloat = 26'),
        (card, 'val row=maxOf(dp(116),seats.maxOfOrNull{it.measuredHeight+dp(6)}?:0)', rooms, 'let row = max(116, (heights.max() ?? 0) + 6)'),
        (card, 'scale=minOf(width/3,row)/2.4f', rooms, 'let scale = min(seatWidth, row) / 2.4'),
        (card, 'd.y>0.5 ->r.offsetTo(reachX-r.width()/2,tableInk.bottom+gap)', rooms,
         'if d.y > 0.5 { r = CGRect(origin: CGPoint(x: reachX - size.width / 2, y: table.maxY + gap), size: size) }'),
        (card, 'd.x>0.99->r.offsetTo(tableInk.right+gap,-r.height()/2)', rooms, 'else if d.x > 0.99 { r = CGRect(origin: CGPoint(x: table.maxX + gap, y: -size.height / 2), size: size) }'),
        (card, 'd.x< -0.99->r.offsetTo(tableInk.left-gap-r.width(),-r.height()/2)', rooms,
         'else if d.x < -0.99 { r = CGRect(origin: CGPoint(x: table.minX - gap - size.width, y: -size.height / 2), size: size) }'),
        (card, 'var tries=0;while(crowded(boxes)&&tries++<12){gap+=dp(4);boxes=place(gap)}', rooms, 'while crowded(boxes) && tries < 12 { tries += 1; gap += 4; boxes = at(gap) }'),
        (card, 'val padTop=titleSpace?.let{maxOf(0f,dp(TEXT_GAP)-it)}?:dp(PAD_TOP).toFloat()', rooms, 'drawingTop = max(size.height, inkBottom + MPXTableCard.textGap)'),
        (card, 'val padBottom=statusSpace?.let{maxOf(0f,dp(TEXT_GAP)-it)}?:dp(PAD_BOTTOM).toFloat()', rooms, 'let y = drawingBottom + max(0, MPXTableCard.textGap - inkTop)'),
    ]
    for kotlin_source, kotlin, swift_source, swift in rules:
        check(kotlin in kotlin_source, f'13 December feedback: Android {FEEDBACK_COMMIT[:7]} no longer has: {kotlin[:80]}')
        check(swift in swift_source, f'13 December feedback: iOS lacks the Android rule: {swift[:80]}')
    compared += len(rules)
    # The rules 0e834a7 replaced are gone: the plants under the players, the grid of the table card.
    for old, source, label in [('foliageCrop.zPosition = 1.8', scene, 'the cross court\'s plants under the players'),
                               ('foliageCrop.zPosition = 3.05', classic, 'the classic court\'s plants under the players'),
                               ('Grid(horizontalSpacing: 0, verticalSpacing: 0)', rooms, 'the table card\'s 3 x 3 grid')]:
        check(old not in source, f'13 December feedback: MultiPong still has {label} ({old})')
        compared += 1
    # The images: the plants' cut-outs have their painting's size (Android uses them only then), the loading picture Android's.
    assets = ROOT / 'Resources' / 'MultiPongAssets.xcassets'
    for name, android_name in [('mpx_sunset_portrait_plants', 'cross_sunset_portrait_plants'),
                               ('mpx_sunset_landscape_plants', 'cross_sunset_landscape_plants'),
                               ('mpx_loading_action', 'cross_loading_action')]:
        png = assets / (name + '.imageset') / (name + '.png')
        ios_size = image_size(png.read_bytes()) if png.is_file() else None
        android_size = image_size(feedback_blob(android, f'app/src/main/res/drawable-nodpi/{android_name}.webp'))
        check(ios_size is not None and ios_size == android_size, f'13 December feedback: {name}.png is {ios_size}, Android {android_size}')
        compared += 1
    check(image_size((assets / 'mpx_sunset_portrait_plants.imageset' / 'mpx_sunset_portrait_plants.png').read_bytes()) == (941, 1672),
          'the portrait plants are not the painting\'s 941 x 1672')
    check(image_size((assets / 'mpx_sunset_landscape_plants.imageset' / 'mpx_sunset_landscape_plants.png').read_bytes()) == (1794, 877),
          'the landscape plants are not the painting\'s 1794 x 877')
    return compared


def main():
    # Non-ASCII failure texts must not crash a Windows console (cp1252).
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(errors='backslashreplace')
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--android', help='path to the MinikCrossPong checkout (read-only)')
    parser.add_argument('--write-catalog', action='store_true', help='regenerate MultiPong/MPTextCatalog.swift from --android')
    args = parser.parse_args()

    if args.write_catalog:
        if not args.android:
            print('--write-catalog needs --android')
            return 2
        # v36 round (2026-12-07): AppText.kt and its five row files at CATALOG_COMMIT.
        rows, digest = android_catalog_v36(pathlib.Path(args.android))
        write_catalog(rows, digest, CATALOG_COMMIT, CATALOG_SOURCE)
        print(f'Wrote {CATALOG.relative_to(ROOT)}: {len(rows)} rows')
        return 0

    view = read('MultiPong/ModernPongView.swift')
    models = read('MultiPong/MPMultiplayerModels.swift')
    controller = read('MultiPong/MPController.swift')
    check(re.search(r'struct ModernPongView: View', view), 'ModernPongView is missing')
    check('init(experience: ModernPongExperience = .full, commerce: MinikCommerceController? = nil, onClose: @escaping (ModernPongResult?) -> Void' in view,
          'ModernPongView(experience:commerce:onClose:) changed')
    check(re.search(r'enum ModernPongExperience: String, Codable \{\s*case full, simple', models), 'ModernPongExperience changed')
    check('struct ModernPongResult: Codable, Equatable { var playerPoints: Int; var opponentPoints: Int; var won: Bool }' in controller,
          'ModernPongResult changed')

    repository = read('MultiPong/MPRepository.swift')
    check('database.reference().child("minikCrossPong")' in repository, 'Firebase root is not minikCrossPong')
    check('static let appName = "minik-cross-pong"' in repository, 'Firebase app name is not minik-cross-pong')
    check('static let bundleIdentifier = "com.appsbybros.minik.crosspong"' in repository, 'bundle id check changed')
    for other in ('child("minikPingPong")', 'child("tripleShot")', '"minik-ping-pong"'):
        check(other not in repository, f'MPRepository.swift references {other}')

    ads = read('MultiPong/MPAds.swift')
    check(re.search(r'func interstitialUnit\(experience: ModernPongExperience\) -> String\? \{ nil \}', ads), 'an ad unit is configured')
    for path in sorted((ROOT / 'MultiPong').glob('*.swift')):
        check('ca-app-pub-' not in path.read_text(encoding='utf-8'), f'{path.name} contains an AdMob ID')

    rules_path = ROOT / 'Tests' / 'MultiPongFirebase' / 'rules' / 'merged.json'
    rules = json.loads(rules_path.read_text(encoding='utf-8'))['rules']
    check(rules.get('.read') is False and rules.get('.write') is False, 'merged rules open the root')
    check('minikCrossPong' in rules and 'minikPingPong' in rules and 'tripleShot' in rules, 'merged rules lack a subtree')
    check('minikCrossTeams' in rules, 'merged rules lack the team-room root minikCrossTeams (5c1aa4d)')
    # 5c1aa4d: the fragment adds minikCrossPong/receptionPreferences (in the merged candidate since Android cae4ee6).
    fragment = json.loads((ROOT / 'Tests' / 'MultiPongFirebase' / 'rules' / 'crosspong.fragment.json').read_text(encoding='utf-8'))['rules']
    check('receptionPreferences' in fragment.get('minikCrossPong', {}), 'the minikCrossPong fragment lacks receptionPreferences (5c1aa4d)')
    for name in ('minikPingPong', 'minikCrossPong', 'minikPongTeams', 'minikCrossTeams'):
        check('slow' in rules.get(name, {}).get('receptionPreferences', {}).get('$uid', {}), f'merged rules lack {name}/receptionPreferences (cae4ee6)')
    check('leaderboard' not in rules.get('minikCrossPong', {}), 'minikCrossPong has a leaderboard rule')
    committed, worktree = documented_hashes()
    # Stage 4 (2026-11-09): the rules mirror follows Android STAGE1_COMMIT (dd94c09), byte for byte (check_stage4), not the
    # ANDROID_COMMIT hash recorded in the document.

    team_room = read('MultiPong/CrossTeamRoom.swift')
    check('static let protocolName = "cross-teams-v1"' in team_room, 'the team protocol name changed')
    check(team_room.count('"minikCrossTeams/') >= 3, 'the team rooms left the minikCrossTeams root')
    assets = ROOT / 'Resources' / 'MultiPongAssets.xcassets'
    for name in ['mpx_pose_atlas.dataset', 'mpx_menu_music.dataset', 'mpx_sunset_portrait.imageset', 'mpx_sunset_landscape.imageset',
                 'mpx_menu_portrait.imageset', 'mpx_menu_landscape.imageset', 'mpx_tournament_remove.imageset',
                 # Android 0e834a7: the plants' colour cut-outs and the loading picture (check_feedback_1213).
                 'mpx_sunset_portrait_plants.imageset', 'mpx_sunset_landscape_plants.imageset', 'mpx_loading_action.imageset']:
        check((assets / name / 'Contents.json').is_file(), f'MultiPongAssets lacks {name}')
    for character in ['minik', 'miniko', 'coach67', 'kyra', 'flare', 'gaya', 'mia', 'amber', 'comet', 'june', 'moshiko']:
        for name in [f'mpx_pose_{character}', f'mpx_pose_{character}_walk', f'mpx_team_{character}']:
            check((assets / (name + '.imageset') / 'Contents.json').is_file(), f'MultiPongAssets lacks {name}')

    for path in sorted((ROOT / 'Tests' / 'MultiPongTests').glob('*.swift')):
        check('@testable import MinikMultiPingPong' in path.read_text(encoding='utf-8'), f'{path.name} lacks @testable import')
    for folder in ('MultiPong', 'Tests/MultiPongTests'):
        for path in sorted((ROOT / folder).glob('*.swift')):
            check(balanced(path.read_text(encoding='utf-8')), f'{folder}/{path.name}: unbalanced brackets')

    # Languages: MPText, the target's CFBundleLocalizations and the catalog columns agree.
    text_source = read('MultiPong/MPText.swift')
    declared = re.search(r'static let languages: Set<String> = \[([^\]]*)\]', text_source)
    check(declared and sorted(re.findall(r'"([a-z]+)"', declared.group(1))) == sorted(LANGUAGES), 'MPText.languages changed')
    columns = re.search(r'static let columns = \[([^\]]*)\]', text_source)
    check(columns and re.findall(r'"([a-z]+)"', columns.group(1)) == COLUMNS, 'MPText.columns changed')
    project = read('project.yml')
    target = re.search(r'\n  MinikMultiPingPong:\n(.*?)\n  [A-Za-z]\w*:\n', project, re.S)
    localizations = target and re.search(r'CFBundleLocalizations: \[([^\]]*)\]', target.group(1))
    check(localizations and sorted(v.strip() for v in localizations.group(1).split(',')) == sorted(LANGUAGES),
          'CFBundleLocalizations of MinikMultiPingPong differs from the six app languages')
    try:
        catalog = swift_rows(CATALOG.read_text(encoding='utf-8'))
        check_catalog(catalog)
    except (OSError, ValueError, IndexError) as error:
        catalog = []
        failures.append(f'MPTextCatalog.swift could not be read: {error}')
    table = {key: values for _, key, values in catalog}
    sources = ''.join(path.read_text(encoding='utf-8') for path in sorted((ROOT / 'MultiPong').glob('*.swift')) if path != CATALOG)
    try:
        overrides = resource_overrides(text_source)
        check_overrides(overrides, table, sources)
    except (ValueError, IndexError) as error:
        overrides = {}
        failures.append(f'MPText.resourceTexts could not be read: {error}')

    # Stage 1 (2026-11-09): read from --android, or from the MinikCrossPong checkout next to this repository.
    stage1_android = pathlib.Path(args.android) if args.android else ROOT.parent.parent / 'MinikCrossPong'
    # Store setup round 2: the pairs Android 0e834a7 replaced, before the earlier checks look for them (has_pair).
    try:
        FEEDBACK_SUPERSEDED.update(feedback_superseded(stage1_android))
    except (OSError, ValueError) as error:
        failures.append(f'13 December feedback: the replaced texts could not be read ({stage1_android}): {error}')
    try:
        print(f'Stage-1 values compared with Android {STAGE1_COMMIT[:7]}: {check_stage1(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'stage-1 Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'Stage-2 values compared with Android {STAGE1_COMMIT[:7]}: {check_stage2(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'stage-2 Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'Stage-3 values compared with Android {STAGE1_COMMIT[:7]}: {check_stage3(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'stage-3 Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'Stage-4 values compared with Android {STAGE1_COMMIT[:7]}: {check_stage4(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'stage-4 Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'Stage-5 values compared with Android {STAGE1_COMMIT[:7]}: {check_stage5(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'stage-5 Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'v36 game values compared with Android {V36_GAME_COMMIT[:7]}: {check_v36_game(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'v36 game Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'iOS-only fixes (2026-11-10) checked: {check_ios_fixes(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'iOS-only fix check failed ({stage1_android}): {error}')
    try:
        print(f'v36 screens values compared with Android {CATALOG_COMMIT[:7]}: {check_screens_v36(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'v36 screens Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'v36 court values compared with Android {COURT_V36_COMMIT[:7]}: {check_court_v36(stage1_android, sources)}')
        print(f'v36 strip values compared with Android {STRIP_COMMIT[:7]}: {check_strip_v36(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'v36 court Android comparison failed ({stage1_android}): {error}')
    try:
        print(f'13 December feedback values compared with Android {FEEDBACK_COMMIT[:7]}: {check_feedback_1213(stage1_android, sources)}')
    except (OSError, ValueError, IndexError, AttributeError) as error:
        failures.append(f'13 December feedback Android comparison failed ({stage1_android}): {error}')

    if args.android:
        android = pathlib.Path(args.android)
        for rel, expected in sorted(committed.items()):
            blob = subprocess.run(['git', '-C', str(android), 'show', f'{ANDROID_COMMIT}:{rel}'], capture_output=True)
            if blob.returncode != 0:
                failures.append(f'Android file missing at {ANDROID_COMMIT[:7]}: {rel}')
                continue
            check(hashlib.sha256(blob.stdout).hexdigest() == expected, f'Android file changed: {rel}')
        # Stage 5: the files the audit compares (the "working-tree" list) are read as committed at ANDROID_COMMIT.
        for rel, expected in sorted(worktree.items()):
            try:
                content = android_file(android, rel)
            except OSError:
                failures.append(f'Android file missing at {ANDROID_COMMIT[:7]}: {rel}')
                continue
            check(hashlib.sha256(content).hexdigest() == expected, f'Android file changed at {ANDROID_COMMIT[:7]}: {rel}')
        check(APP_TEXT in worktree, f'{APP_TEXT} is not listed in the working-tree hashes')
        try:
            # v36 round (2026-12-07): the catalog follows AppText.kt and its five row files at CATALOG_COMMIT.
            expected_rows, digest = android_catalog_v36(android)
            check([(c, k, v) for c, k, v in catalog] == [(c, k, v) for c, k, v in expected_rows],
                  f'MPTextCatalog.swift differs from the Android catalog at {CATALOG_COMMIT[:7]} (run with --write-catalog)')
            check(digest in CATALOG.read_text(encoding='utf-8'), 'MPTextCatalog.swift names another Android catalog')
            print(f'Catalog rows compared with Android {CATALOG_COMMIT[:7]}: {len(expected_rows)}')
        except (OSError, ValueError, IndexError) as error:
            failures.append(f'Android AppText.kt could not be read: {error}')
        for suffix in [''] + ['-' + lang for lang in COLUMNS]:
            check(STRINGS.format(suffix) in worktree, f'{STRINGS.format(suffix)} is not listed in the working-tree hashes')
        try:
            compared = check_resources(android, table, overrides)
            print(f'Android strings.xml texts compared with MPText: {compared}')
        except (OSError, ValueError, IndexError) as error:
            failures.append(f'Android strings.xml could not be compared: {error}')
        for suffix in [''] + list(FOLDERS.values()):
            check(JOURNEY.format(suffix) in worktree, f'{JOURNEY.format(suffix)} is not listed in the working-tree hashes')
        try:
            compared = check_journey(android, journey_texts(text_source))
            print(f'Android journey.xml texts compared with MPText: {compared}')
        except (OSError, ValueError, IndexError) as error:
            failures.append(f'Android journey.xml could not be compared: {error}')
        for suffix in [''] + list(FOLDERS.values()):
            check(ISSUE.format(suffix) in worktree, f'{ISSUE.format(suffix)} is not listed in the working-tree hashes')
        try:
            compared = check_journey(android, journey_texts(text_source, 'issueTexts'), ISSUE, 'issueTexts')
            print(f'Android issue_review.xml texts compared with MPText: {compared}')
        except (OSError, ValueError, IndexError) as error:
            failures.append(f'Android issue_review.xml could not be compared: {error}')
        print(f'Android hashes checked: {len(committed)} at {ANDROID_COMMIT[:7]}, {len(worktree)} compared files at {ANDROID_COMMIT[:7]}')

    if failures:
        print('FAILED')
        for message in failures:
            print(' -', message)
        return 1
    print('OK: Multi Ping Pong static audit passed')
    return 0


if __name__ == '__main__':
    sys.exit(main())
