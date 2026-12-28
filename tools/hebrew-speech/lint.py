"""Checks a recording text against the owner's rules (~/.claude/skills/minik-hebrew-speech/rules.md) before Azure
records it, so a known mistake never reaches a check page again (owner, 2026-12-19: "You must learn from our past
tries and I should not check everything from the start every time").

    python -I lint.py [--app plus|mathplus] [--new REV] [--all]

--new REV (default 267908d1~1): only the texts whose clip is not in recorded*.json at REV, i.e. not heard yet.
Every flag names the rule; a text is clean only when nothing is flagged. A flag can be wrong (a word that is right
plain): then say so in the text's override comment, never skip the check.
"""
import json
import re
import subprocess
import sys
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

HEB = r'[֐-׿]'
NIQQUD = re.compile(r'[֑-ׇ]')

# Plural imperatives whose plain spelling Hila reads as a past tense or with the wrong vowels (rules.md 1). A word
# here must reach Azure inside {ipa|word}, with vowel marks, or after ‖ (הקישו).
IMPERATIVES = set('''
הקישו והקישו לחצו ולחצו בחרו ובחרו גררו וגררו נסו ונסו ספרו וספרו פתרו ופתרו צבעו שחקו ושחקו מצאו ומצאו הזיזו
הקשיבו והקשיבו השלימו העלו ואמרו אמרו השוו קראו וקראו שימו ושימו כוונו התחילו והתחילו ותיהנו פתחו ופתחו בדקו ובדקו
השמיעו דלגו עדכנו רעננו חזרו וחזרו שנו הראו סדרו מתחו הכניסו והכניסו הוציאו הפכו והפכו גלו כתבו ציירו סמנו מחקו שלחו
עברו המשיכו הפעילו אשרו בטלו שתפו הזינו הקלידו רשמו קבלו תפסו זרקו בעטו ובעטו הבקיעו הוסיפו והוסיפו הסירו החזירו
הדביקו חברו התאימו השאירו עזרו ענו זכרו חשבו שמעו תנו קחו לכו קפצו הקפיצו עצרו גלגלו הרימו שלמו קנו
'''.split())

# Words Hila says wrong plain (rules.md 2-4) and the approved form to use.
WORDS = {
    'בכל': '{be.ˈχol|בכל} (Be-chol; owner 2026-12-19 heard "Be-hal")',
    'מעולה': 'me-u-LE (owner 2026-12-19 heard "me-u-la")',
    'תשובה': '{tʃu.ˈvaː|תשובה} or {tʃuˈva}',
    'תשובות': "ת'שובות",
    'משחק': 'plain is usually fine in a sentence; alone see rules.md 4',
    'השער': '{ha.ˈʃa.ʔaʁ|השער}', 'חלק': '{ˈχe.lek|חלק}', 'הספרות': '{ha.sfa.ˈʁot|הספרות}', 'כלפי': '{kla.ˈpej|כלפי}',
    'שלמעלה': '{ʃe.le.ˈma.la|שלמעלה}', 'שלמטה': '{ʃe.le.ˈma.ta|שלמטה}', 'לסל': '{laa.ˈsal|לסל}',
    'תורכם': '{toʁ.ˈχem|תורכם} (owner 2026-12-19 heard "Torkam")',
    'שווה': '"equals" is the masculine {ʃa.ˈve|שווה}: after a feminine number (שבע עשרה) Hila said sha-VA (2026-12-19)',
    # 2026-12-20, the catch and Magic Lab pages:
    'שבעים': '{ʃiv.ˈim|שבעים}: plain, "מצאו את המספר שבעים" got a deep ע (the approved "שבעים וחמש" has none)',
    'משתנה': '{miʃ.ta.ˈne|משתנה} (mish-ta-NE)', 'כצוות': '{ke.ˈtse.vet|כצוות} (צֶוֶת is stressed on TSE; ke-tse-VET was rejected 2026-12-20)',
    'אילו': '{ˈej.lu|אילו}: after "הקשיבו למילה." Hila said i-lu (= אִלּוּ "if"); plain at the very start was ei-lu',
    'מתחת': '{mi.ˈta.χat|מתחת} (mi-TA-chat)', 'נתרגל': '{ne.taʁ.ˈgel|נתרגל} (not ni-te-re-gel)',
    'שולחן': '{ʃul.ˈχan|שולחן}', 'השולחן': 'הַ{ʃul.ˈχan|שֻּׁלְחָן} (ha-shul-CHAN; Hila said ha-shu-la-chan)',
    'לשולחן': 'לַ{ʃul.ˈχan|שֻּׁלְחָן}', 'חיריק': '{χi.ˈʁik|חיריק}', 'שורוק': '{ʃu.ˈʁuk|שורוק}',
    'קובוץ': '{ku.ˈbuts|קובוץ}', 'וקובוץ': '{ve.ku.ˈbuts|וקובוץ}', 'בלונים': '{ba.lo.ˈnim|בלונים}',
    # 2026-12-24, the picture words (recorded plain, never on a check page; measured with the phoneme recognizer).
    # The fixes are on the page minik-hebrew-words-20261224.html, waiting for the owner.
    'ברווז': '{baaʁ.ˈvaaz|ברווז}. alone, {baaʁ.vaz|ברווז} in a sentence, the long "baa" shortened to ~50 ms by whole '
             'pitch periods (plain and בַּרְוָז: "be-re-vez", owner 2026-12-24; rules.md 6d)',
    'ברווזים': '{baaʁ.va.ˈzim|ברווזים}, "baa" shortened (plain: be-ve-ZIM; "צריך שני ברווזים" also said SHE-ni: {ʃnej|שני})',
    'מנורה': '{me.no.ʁaa|מנורה} alone (plain: the last syllable short and low, "me-NO-la"; owner 2026-12-24)',
    'דוד': '{ˈdod|דוד} for uncle (plain alone: "David"; דּוֹד gave de-vod)',
    'לפני': '{lif.ˈnej|לפני} (plain alone: le-fa-NAI, "before me")',
    'חבוש': 'חַבּוּשׁ, the quince (plain: cha-VUSH, "bandaged")',
    'מלפפון': '{me.la.fee.ˈfoon|מלפפון} (plain and {me.la.fe.ˈfon}: me-la-FON, the fe lost)',
    'אופניים': 'אוֹפַנַּיִם, the approved Magic Lab take (plain: o-fa-NEI-yim)',
    'משאית': 'ma-sa-IT (מלרע; owner 2026-12-24 marked ma-SA-it wrong): alone every spelling stressed SA; the first word '
             'of "✂…✂{ma.sa.ˈʔit|משאית}, {ma.sa.ˈʔit|משאית}." stresses IT (rules.md 6d)',
    'דוח': '{ˈdoχ|דוח}: "doch", one syllable (owner 2026-12-24: "DOH not Do-ah"; plain was DU-ach, {ˈdo.aχ} DO-ach)',
    'סיני': '"Chinese" is SI-ni, {ˈsi.ni|סיני} (סִינִי); plain Hila said si-NAI, Mount Sinai (owner 2026-12-24)',
    'שושנת': 'sho-sha-NAT, the construct of שושנה (owner 2026-12-24 marked sho-SHA-nat wrong); with a full a Hila '
             'stresses SHA: shorten and lower it (rules.md 6d)',
    'תרגום': '{taʁ.ˈgum|תרגום} (plain: tir-GUM; תַּרְגּוּם gave te-ar-gum)', 'פולין': '{po.ˈlin|פולין}! po-LIN (owner 2026-12-24 marked PO-lin wrong)',
    'תצפית': 'tats-PIT (owner 2026-12-24: the doubled {taats.ˈpit} sounded TATS-pit): {taats.ˈpiit} with the a shortened '
             'and lowered (rules.md 6d)',
    'דובדבן': '{duv.de.ˈvan|דֻּבְדְּבָן} (plain: duv-DVAN)',
}
# Vowel-marked spellings Hila still read wrong (2026-12-20, the catch and Magic Lab pages): the IPA that worked.
POINTED_FAILS = {
    'חֵית': '{ˈχet|חית} (she said "chayit")', 'לָמֵד': '{ˈlam.ed|למד}: LA-med like the approved {ˈda.let|דלת}; לָמֶד and even {ˈla.med} gave la-MED',
    'וָו': '{ˈvav|וו} (she said "va")', 'שִׁין': '{ˈʃin|שין} (she said "shi-in")', 'מִתַּחַת': '{mi.ˈta.χat|מתחת}',
    'שֻׁלְחָן': '{ʃul.ˈχan|שולחן}', 'הַשֻּׁלְחָן': 'הַ{ʃul.ˈχan|שֻּׁלְחָן}', 'לַשֻּׁלְחָן': 'לַ{ʃul.ˈχan|שֻּׁלְחָן}',
    'בָּלוֹנִים': '{ba.lo.ˈnim|בלונים}', 'מִשְׁתַּנֶּה': '{miʃ.ta.ˈne|משתנה}', 'נְתַרְגֵּל': '{ne.taʁ.ˈgel|נתרגל}',
    'מִטָּה': '{mi.ˈta|מיטה} (she said mi-te)', 'דְּלִי': '{ˈdli|דלי} (she said de-li)',
    'הַכַּדּוּר': 'plain הכדור (the dagesh made ha-ka-de-ur, 2026-12-20)', 'למד': '{ˈlam.ed|למד}', 'לָמֶד': '{ˈlam.ed|למד} (לָמֶד put the pitch peak on MED, 2026-12-20)',
    'מִסְפָּרַיִם': '{mis.pa.ˈʁa.jim|מספריים}', 'תַּרְנְגֹלֶת': '{taʁ.ne.ˈgo.let|תרנגולת}',
    'עוּגִיָּה': '{ʔu.gi.ˈja|עוגייה}', 'דֻּבְדְּבָן': '{duv.de.ˈvan|דובדבן}', 'מֶגִ׳יק': "{ˈme.dʒik|מג'יק} (she said megik)",
    # 2026-12-24: a dagesh at the start of a word gave an extra e (rules.md 6b, now on Hila too).
    'דּוֹד': '{ˈdod|דוד} (she said de-vod)', 'תַּרְגּוּם': '{taʁ.ˈgum|תרגום} (she said te-ar-gum)',
    'תַּצְפִּית': 'tats-PIT (she said te-ats-pit; see תצפית)', 'מַשָּׂאִית': 'ma-sa-IT (she said ma-SE-it; see משאית)',
    'דוֹחַ': '{ˈdoχ|דוח} (do-ach; the owner wants doch)', 'שׁוֹשַׁנַּת': 'sho-sha-NAT (she stressed SHA; see שושנת)',
    'בַּרְוָז': '{baaʁ.ˈvaaz|ברווז}. (the same "be-re-vez" as plain; owner 2026-12-24)',
}
POINTED_FAILS = {unicodedata.normalize('NFC', k): v for k, v in POINTED_FAILS.items()}
# Feminine teens: one tag, one stress, X-esRE (rules.md 4); plain, Hila reads the masculine a-sa-RA or splits them.
TEEN = re.compile(r'(אחת|שתים|שלוש|ארבע|חמש|שש|שבע|שמונה|תשע)\s+עשרה')
# ה before ח or ע: Hila says the formal he- (he-cha-vi-la, ve-he-cha-ver); the owner wants ha- ("A-ha-vi-la. There's
# no E-ha-vi-la", 2026-12-16; והחבר "Ve-a-Ha-ver not Ve-e-Ha-ver", 2026-12-19).
HE_BEFORE_GUTTURAL = re.compile(r'^(ו|ש|כש|מ|וכש)?הח')
# ל״ה words: masculine -E, feminine -A; check what they agree with (rules.md 3).
LAMED_HE = set('דומה שונה קשה יפה שווה ששווה עושה רואה בונה שותה קונה רוצה מראה נראה מכסה'.split())

# Words a flag fired on that were checked and are right plain (say how).
CHECKED_PLAIN = {
    'החלקים': 'recognizer 2026-12-19: (ʔe)t-ha-cha-la-KIM, not he-',
}
# Math Plus records every catalog string; a string whose keys all belong to a Minik Plus feature (toyStore.*,
# learningProgress.*) never shows in Math Plus (the check pages leave it out the same way).
FEATURE = re.compile(r'^(part of: )?[a-zA-Z]+\.[\w.]+( %|$)')

SENTENCE_START = re.compile(r'(^|[.!?:;\n]\s*|,\s*|‖)$')


def outside_tags(record):
    """The record with every {ipa|word} tag replaced by spaces of the same length (so positions still match)."""
    return re.sub(r'\{[^{}]*\}', lambda m: ' ' * len(m.group(0)), record)


def check(record):
    flags = []
    plain = re.sub(r'⏸\d+(→\d+)?', ' ', outside_tags(record))
    if '✂' in record or '⁀' in record:
        return flags  # a cut or a join was built by hand around an approved recording
    for m in re.finditer(HEB + r'+(?:[\'׳]' + HEB + r'+)?', plain):
        word = m.group(0)
        if unicodedata.normalize('NFC', word) in POINTED_FAILS:
            flags.append(('word', word, POINTED_FAILS[unicodedata.normalize('NFC', word)]))
            continue
        if NIQQUD.search(word) or word in CHECKED_PLAIN:
            continue
        if word in IMPERATIVES:
            flags.append(('imperative', word, 'needs IPA or vowel marks (rules.md 1)'))
        elif word in WORDS:
            flags.append(('word', word, WORDS[word]))
        elif word in LAMED_HE:
            flags.append(('gender', word, 'masculine -E or feminine -A? (rules.md 3)'))
        elif HE_BEFORE_GUTTURAL.match(word) and len(word) > 3:
            flags.append(('vowel', word, 'Hila may say the formal he-/ve-he-; the owner wants ha- (A-ha-vi-la, '
                                         've-a-cha-VER): listen, or write it in IPA'))
        elif word in ('מיניק', 'למיניק', 'ומיניק', 'שמיניק'):
            flags.append(('name', word, 'plain name: use an approved tag (rules.md 4)'))
    # A word said alone (a picture's name): Hila guesses the stress of a long word (סוכריות su-ka-RI-ot, דובדבנים
    # duv-dva-NIM; owner 2026-12-19). Look it up (vowels and stress) and write it in IPA.
    if re.fullmatch(r'\s*' + HEB + r'{5,}[.!?]?\s*', plain) and not NIQQUD.search(record) and '{' not in record:
        flags.append(('alone', record.strip(), 'a long word alone: write its stress in IPA from a dictionary'))
    # A syllable said alone (the Magic Lab's sounds): with vowel marks Hila said גִּי "gey", גּוֹ "ge-vo", דֶּה "de-he",
    # תֶּה "te-e", דִּי "dey" (2026-12-20). Write it in IPA ({ˈda|דָּה}); for gi only {ɡi|גי} without a stress mark worked.
    bare = NIQQUD.sub('', record.strip()).strip('.!?')
    if '{' not in record and '־' not in record and NIQQUD.search(record) and re.fullmatch(HEB + '{1,3}', bare):
        flags.append(('syllable', record.strip(), 'a syllable alone: IPA worked for all 20 that failed with vowel marks '
                                                  '(rules.md 4, 2026-12-20); keep marks only if this one was approved'))
    for m in TEEN.finditer(plain):
        flags.append(('number', m.group(0), 'a feminine teen: one tag, one stress, X-esRE (rules.md 4)'))
    for m in re.finditer(r'\{([^{}|]*)\|([^{}]*)\}', record):
        ipa, word, before, after = m.group(1), m.group(2), record[:m.start()], record[m.end():]
        if re.search(r'([aeiou])\1', ipa) and not re.search(r'([aeiou])\1\.?[aeiou]', ipa):
            flags.append(('vowel', ipa, 'a doubled vowel became an extra syllable (בחדר "בה-החדר", לתיק "להעתיק", '
                                        '2026-12-19; לחצר "La-a-ha-tzer" 2026-12-20); only before another vowel '
                                        '(shvaa.es) it kept one: check it, and shorten a long one by whole pitch periods '
                                        '(rules.md 6d, _work/voice-words-20261224/shorten.py)'))
        if SENTENCE_START.search(before) and ((word.startswith('מיניק ') and word != 'מיניק פלוס') or
                                              (word == 'מיניק' and re.match(r'\s*(\{|' + HEB + ')', after))):
            flags.append(('name', word, 'the name before its verb: add ⏸50→40 after {ˈmi.nɪk|מיניק} (8 film sentences '
                                        'rejected plain or as {ˈmi.nɪk hiʁ.ˈgiʃ}, 2026-12-19; rules.md 4)'))
        if word == 'מיניק' and not SENTENCE_START.search(before):
            flags.append(('name', word, 'inside a sentence the single tag loses its stress: one tag with the word '
                                        'before it, one stress ({ne.ged.ˈmi.nɪk|נגד מיניק}, rules.md 4)'))
        elif word == 'מיניק' and re.match(r'\s*(פלוס|Plus|Math|English)', after):
            flags.append(('name', word, 'a name before פלוס is one name: one tag, one stress on MI'))
        elif word == 'למיניק' and re.match(r'\s+' + HEB, after):
            flags.append(('name', word, 'le-mi-NIK before more words: add ⏸50→40 after it (rules.md 4, 7.7)'))
        elif word in ('הקישו', 'והקישו') and not SENTENCE_START.search(before):
            flags.append(('stress', word, 'later in a sentence: split before it with ‖ (rules.md 1)'))
    # A digit before a noun takes the noun's gender (7 ימים = שבעה ימים); after a noun ("לרמה 2") the plain count is right.
    for m in re.finditer(r'\d[\d,.]*(?=\s+' + HEB + ')', plain):
        flags.append(('number', m.group(0),
                      'say it in words with the noun\'s gender (7 ימים = שבעה ימים, 2 תמונות = שתי תמונות)'))
    # לרמה before a number (or last, where a number clip follows) is le-ra-MA. Plain and with vowel marks (לְרָמָה)
    # Hila said la-ra-MA (owner 2026-12-21; her vowel F1 ~720 Hz, her e is ~600); {le.ʁa.ˈma|לרמה} worked. לרמה הבאה,
    # לרמה הזאת ("the next/this level") are definite and stay la-.
    for m in re.finditer(r'(?<![֐-׿])(לרמה|לְרָמָה)(?=\s*\d|[!?.]?\s*$)', plain):
        flags.append(('vowel', m.group(0), 'before a number: {le.ʁa.ˈma|לרמה} (le-ra-MA); plain and לְרָמָה gave la-'))
    for sym in sorted(set(re.findall(r'[<>%+=·•/&*#@()\[\]~|]', plain))):
        flags.append(('symbol', sym, 'Hila reads it aloud or wrongly ("> " is "גדול מ"): write what to say'))
    if re.search(r'[A-Za-z]', plain):
        flags.append(('english', ' '.join(re.findall(r'[A-Za-z][A-Za-z\- ]*[A-Za-z]|[A-Za-z]', plain)),
                      'a Latin word: say it as an Israeli would, in IPA ({ʔep.ˈstoʁ|App Store}), or leave it out'))
    return flags


def recorded_at(rev, name):
    out = subprocess.run(['git', 'show', f'{rev}:tools/hebrew-speech/{name}'], capture_output=True, cwd=HERE)
    return json.loads(out.stdout.decode('utf-8')) if out.returncode == 0 else {}


def main(argv):
    import hebrew_speech as hs
    sys.stdout.reconfigure(encoding='utf-8')
    app = argv[argv.index('--app') + 1] if '--app' in argv else 'plus'
    rev = argv[argv.index('--new') + 1] if '--new' in argv else '267908d1~1'
    if app == 'mathplus':
        hs.use_app('mathplus')
    texts = hs.collect_mathplus() if app == 'mathplus' else hs.collect()
    old = {} if '--all' in argv else recorded_at(rev, 'recorded-mathplus.json' if app == 'mathplus' else 'recorded.json')
    old.update({} if '--all' in argv else hs.approved_clips())  # heard and approved on a check page
    count = 0
    for k, entry in sorted(texts.items(), key=lambda kv: kv[1]['text']):
        if hs.clip_name(k) in old:
            continue
        english = entry.get('english') or []
        if app == 'mathplus' and english and all(FEATURE.match(e) for e in english):
            continue
        flags = check(entry['record'])
        if flags:
            count += 1
            print(f"\n{entry['text']}\n  record: {entry['record']}")
            for kind, what, why in flags:
                print(f'  [{kind}] {what}: {why}')
    print(f'\n{count} texts flagged')


if __name__ == '__main__':
    main(sys.argv)
