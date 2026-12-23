"""The Magic Lab's Hebrew (Sources/MagicLab): every text it says in Hila's voice, for hebrew_speech.collect().

What the lab says in Hebrew (MagicLabVoice.parts and hostParts):
- a syllable's sound ("מָה"): its own clip, "magiclab sound " and the spelling with each point named
  (LabSpeech.soundClipKey), because מָה and מֶה lose their points in HebrewRecordedSpeech.key;
- a word or a sentence the child reads (LabContent.words and sentences, fully pointed): the clip of its text;
- the host's lines (magicLab.* and magicLabEn.* in the catalog, in Minik Plus with the Hebrew menu, for the Hebrew lab
  and for the English lab): the clip of the plain text, and the unit's end as one text ("כל הכבוד! סיימתם יחידה!"
  and what comes next, MagicLabGame.showUnitEnd).

The Android lab gives the phone's voice respellings that the owner chose by ear (LabSpeech.kt and LabVoice.kt, the
Hebrew-voice rounds 4c7c1b2, b3349dc, d626b07, fc2ac27 and 73c1a3a). Hila is told the same decisions below, in the
notation of rules.md. A text whose clip already exists (a vocabulary word, an approved sentence) keeps its recording.
"""

import re
import unicodedata
from pathlib import Path

HERE = Path(__file__).resolve().parent
LAB = HERE.parents[1] / 'Sources' / 'MagicLab'

DAGESH, SHIN_DOT, SIN_DOT = 'ּ', 'ׁ', 'ׂ'
KAMATZ, HIRIK, SEGOL, HOLAM = 'ָ', 'ִ', 'ֶ', 'ֹ'
VAV, HE, YOD = 'ו', 'ה', 'י'
MARK_NAMES = {'ְ': 'shva', 'ִ': 'hirik', 'ֵ': 'tsere', 'ֶ': 'segol', 'ַ': 'patach',
              'ָ': 'kamatz', 'ֹ': 'holam', 'ֻ': 'kubutz', DAGESH: 'dagesh', SHIN_DOT: 'shindot',
              SIN_DOT: 'sindot'}
VOWELS = {'a': 'a', 'i': 'i', 'o': 'o', 'e': 'e', 'u': 'u'}


def is_mark(c):
    o = ord(c)
    return 0x0591 <= o <= 0x05C7 and o not in (0x05BE, 0x05C0, 0x05C3, 0x05C6)


def normalize(text):
    """LabNikud.normalize: each letter's marks in one order (shin or sin dot, dagesh, then the vowel)."""
    out, cluster = [], []

    def flush():
        if cluster:
            rank = {SHIN_DOT: 0, SIN_DOT: 0, DAGESH: 1}
            out.append(cluster[0])
            out.extend(sorted(cluster[1:], key=lambda m: rank.get(m, 2)))  # sorted() is stable, as Kotlin's sortedBy
            cluster.clear()

    for c in text:
        if is_mark(c) and cluster:
            cluster.append(c)
        else:
            flush()
            cluster.append(c)
    flush()
    return ''.join(out)


def plain(text):
    return ''.join(c for c in text if not is_mark(c))


# ---- The sounds (LabSpeech.syllable) ------------------------------------------------------------------------------------

# Spellings that would read as another word (תָּה is "tea"); a rafe פ with a or e could be read as פֹּה or פֶּה.
SOUND_OVERRIDES = {normalize(k): normalize(v) for k, v in [
    ('תָּה', 'תָּא'), ('פָּה', 'פָּא'), ('שָׁה', 'שָׁא'), ('זָה', 'זָא'), ('נָה', 'נָא'), ('גָּה', 'גָּא'), ('תּוֹ', 'טוֹ'),
    ('פָה', 'פָא'), ('פֶה', 'פֶא'),
]}


def sound_spelling(letter, vowel, dagesh=False, dot=None):
    """A syllable's sound as a tiny pointed word that reads one way: the vowel's letter added, and letters swapped
    for ones that sound the same where that is clearer (rafe ב is ו, כּ is ק, rafe כ is ח, שׂ is ס, ע is א)."""
    if letter == 'ב':
        base = ['ב', DAGESH] if dagesh else ['ו']
    elif letter == 'כ':
        base = ['ק'] if dagesh else ['ח']
    elif letter == 'פ':
        base = ['פ', DAGESH] if dagesh else ['פ']
    elif letter == 'ש':
        base = ['ס'] if dot == SIN_DOT else ['ש', SHIN_DOT]
    elif letter == 'ע':
        base = ['א']
    elif letter in 'דגת':
        base = [letter, DAGESH]
    else:
        base = [letter]
    base += {'a': [KAMATZ, HE], 'i': [HIRIK, YOD], 'o': [VAV, HOLAM], 'e': [SEGOL, HE], 'u': [VAV, DAGESH]}[vowel]
    spelled = normalize(''.join(base))
    return SOUND_OVERRIDES.get(spelled, spelled)


def sound_clip_key(spelling):
    """LabSpeech.soundClipKey: "magiclab sound מ kamatz ה"."""
    return 'magiclab sound ' + ' '.join(MARK_NAMES.get(c, c) for c in normalize(spelling))


def lab_words():
    """(pointed, picture) of LabContent.words."""
    source = (LAB / 'MagicLabContent.swift').read_text(encoding='utf-8')
    block = source[source.index('static let words: [LabWord] = ['):]
    block = block[:block.index('\n    ]')]
    return [(normalize(m.group(1)), m.group(2)) for m in re.finditer(r'\bw\("([^"]+)", "([^"]+)"\)', block)]


def lab_sentences():
    """(pointed, scene) of LabContent.sentences."""
    source = (LAB / 'MagicLabContent.swift').read_text(encoding='utf-8')
    return [(normalize(m.group(1)), m.group(2)) for m in re.finditer(r'LabSentence\("([^"]+)", "([^"]+)"', source)]


def lab_string(name):
    source = (LAB / 'MagicLabContent.swift').read_text(encoding='utf-8')
    return re.search(r'static let ' + name + r' = "([^"]+)"', source).group(1)


def sound_letters():
    """LabSpeech.soundLetters: the first letters of the words, the potion letters and ב כ פ."""
    letters = {w[0] for w, _ in lab_words()} | set(lab_string('potionLetters')) | set(lab_string('dageshLetters'))
    return sorted(letters)


def sounds():
    """{spelling: English} of every sound the lab can say (LabSpeech.soundSpellings)."""
    out = {}
    for letter in sound_letters():
        for vowel in 'aioeu':
            for dagesh in (False, True):
                for dot in ((SHIN_DOT, SIN_DOT) if letter == 'ש' else (None,)):
                    spelling = sound_spelling(letter, vowel, dagesh, dot)
                    out.setdefault(spelling, f'Magic Lab: the sound of {letter} with the vowel "{vowel}"')
    return out


# ---- How Hila is told to say the lab's words ------------------------------------------------------------------------

# The host's lines (whole words, or a phrase; respellings.tsv adds מיניק, למיניק, בחרו, ובחרו, הקשיבו, מצאו, לחצו, נסו).
LAB_SAID = {
    # Imperatives (Android LabSpeech.imperatives, checked by the owner's ear on Android).
    'עזרו': '{ʔiz.ˈʁu|עזרו}',                 # iz-RU ("help!"), as the approved Toy Store line
    'קראו': '{kiʁ.ˈʔu|קראו}',                 # kir-U ("read!"), not kar-U ("they read")
    'הראו': '{haʁ.ˈʔu|הראו}',                 # har-U ("show!")
    'ומצאו': '{u.mits.ˈʔu|ומצאו}',            # u-mits-U, as the approved מצאו
    # Past tense, second person plural: the stress on the last syllable.
    'סיימתם': 'סִיַּמְתֶּם', 'למדתם': 'לְמַדְתֶּם', 'שלמדתם': 'שֶׁלְּמַדְתֶּם', 'עליתם': 'עֲלִיתֶם', 'ניצחתם': 'נִצַּחְתֶּם',
    'משתנה': 'מִשְׁתַּנֶּה',                    # mish-ta-NE
    'נתרגל': 'נְתַרְגֵּל',                      # ne-tar-GEL
    'ייפתח': 'יִפָּתַח',                        # (the topic) will open: yi-pa-TACH, not yif-TACH
    'למעבדת': '{le.ma.ʔa.ba.ˈdat|למעבדת}',    # le-ma-a-ba-DAT
    'השווא': '{ha.ˈʃva|השווא}',               # the shva
    'בצליל': '{ba.ˈtslil|בצליל}',             # "with the sound": ba-TSLIL
    'מתחילה בצליל.': 'מתחילה {be.ˈtslil|בצליל}.',  # "starts with a sound." (no "the"): be-TSLIL
    'השיקוי': '{ha.ʃi.ˈkuj|השיקוי}',          # ha-shi-KUY (the potion)
    'שיקויי': '{ʃi.ku.ˈjej|שיקויי}',          # potions of (the topic's name)
    # The names of the vowels.
    'חולם': '{χo.ˈlam|חולם}', 'סגול': '{se.ˈgol|סגול}', 'צירה': '{tse.ˈʁe|צירה}', 'וצירה': '{ve.tse.ˈʁe|וצירה}',
    'ופתח': '{ve.pa.ˈtaχ|ופתח}',             # "kamatz and patach": ve-pa-TACH (owner, website 2026-11-04; וּפַתָּח said "ve-te-ah")
    'קמץ': 'קָמָץ',                            # ka-MATS; plain קמץ was "ka-mets" (recognizer, 2026-12-19)
    # Letters on their own are said by name (LETTER_NAMES): "ב, כ ו־פ" is "...and pe" (the owner's ve-pe on Android).
    'ב, כ ו־פ': 'בֵּת, כָּף וְפֵּי',
    'האות ו': 'האות וָו',
    'כמו ס': 'כמו סָמֶךְ',
    'לאות ש': 'לָאוֹת {ʃin|שין}',             # "to the letter shin": la-OT
    'מתחת לאות': 'מתחת לָאוֹת',
    'שׁ ימנית ושׂ שמאלית': 'שִׁין יְמָנִית וְסִין שְׂמָאלִית',
    # The English lab in Hebrew (Android LabVoice.kt, EnHebrewVoice).
    'משפחות': 'מִשְׁפָּחוֹת',                    # mish-pa-CHOT (the owner's choice)
    'ar, or, er': 'אַר, אוֹר, אֶר',
    'R': 'אַר',                               # the letter R by its name
    'E': 'אִי',                               # the letter E by its name
    'Magic': 'מֶגִ׳יק',
    'עושה': 'עוֹשָׂה',                          # a letter (or a vowel) makes: o-SA, not o-SE
    'לתנועה': 'לַתְּנוּעָה',                    # "to the vowel": la-tnu-A
    'יש שם ויש': 'יש שֵׁם ויש',                 # shem (a name), not sham (there)
    'בחלקים': '{be.χa.la.ˈkim|בחלקים}',       # be-cha-la-KIM (in parts)
    'לאות הגדולה': 'לָאוֹת הגדולה', 'לאות הקטנה': 'לָאוֹת הקטנה',
    'ציוותי': '{tsi.vu.ˈtej|ציוותי}',         # teams of (the topic's name)
    # The name first, before its verb: a short break cut out again (the films, owner 2026-12-19; rules.md 4).
    'מיניק מחבר': '{ˈmi.nɪk|מיניק} ⏸50→40 מחבר',
    # The missing sound: ha-cha-SER. Hila said the formal he-cha-SER (recognizer), the he- the owner rejected in
    # החבילה ("There's no E-ha-vi-la", 2026-12-16) and והחבר (2026-12-19).
    'החסר': '{ha.χa.ˈseʁ|החסר}',
}

# The words the child reads that the voice says wrong (Android LabSpeech.content), whole pointed words.
CONTENT_SAID = {normalize(k): v for k, v in [
    ('מִינִיק', '{ˈmi.nɪk|מיניק}'),            # the name, MI-nik
    ('לְמִינִיק', '{le.ˈmi.nɪk|למיניק}'),
    ('אוֹכֵל', '{ʔo.ˈχel|אוכל}'),              # eats, o-CHEL, not the food O-chel
    ('בַּכַּדּוּר', '{ba.ka.ˈduʁ|בכדור}'),        # ba-ka-DUR
    ('קִיוִי', '{ˈki.wi|קיוי}'),                # KI-wi
    ('טִירָה', '{ti.ˈʁa|טירה}'),                # castle, ti-RA
]}

WORD = re.compile(r'[א-ת֑-ׇ]+')


def content_said(text):
    return WORD.sub(lambda m: CONTENT_SAID.get(normalize(m.group(0)), m.group(0)), text)


# The name first and its verb straight after: the owner rejected the films' "מיניק היה שמח מאוד!", "מיניק התעורר
# בבוקר." and five more (2026-12-19, "Came back to not good מיניק"): a short break after the name, cut out again, as the
# approved "עזרו למיניק ⏸50→40 להכין הזמנה!" (rules.md 4).
NAME_FIRST = re.compile(r'^(\{ˈmi\.nɪk\|מיניק\}|\{le\.ˈmi\.nɪk\|למיניק\}) (?=[^\s.!?])')


def sentence_said(pointed):
    return NAME_FIRST.sub(lambda m: m.group(1) + ' ⏸50→40 ', content_said(pointed))


# ---- The host's lines -------------------------------------------------------------------------------------------------

HEBREW_SPOKEN = [
    'magicLab.welcome', 'magicLab.bookHint', 'magicLab.locked',
    # instructions (HebrewLabCourse.instructionKey)
    'magicLab.findSound', 'magicLab.findAlone', 'magicLab.wordPicture', 'magicLab.listenWord', 'magicLab.chunks',
    'magicLab.sentence', 'magicLab.potionSound', 'magicLab.potionPicture', 'magicLab.dageshSound',
    'magicLab.dageshPicture', 'magicLab.findShva', 'magicLab.shinListen', 'magicLab.shinPicture',
    # Minik's lessons (HebrewLabCourse.lineKey)
    'magicLab.teachIntro', 'magicLab.teachSame', 'magicLab.teachVav', 'magicLab.teachYourTurn', 'magicLab.teachDagesh',
    'magicLab.teachWithoutDot', 'magicLab.teachWithDot', 'magicLab.teachShva', 'magicLab.teachMixed',
    'magicLab.teachPotions', 'magicLab.teachWords', 'magicLab.teachSentences', 'magicLab.teachChallenge',
    'magicLab.teachShin', 'magicLab.teachDotRight', 'magicLab.teachDotLeft',
]
ENGLISH_SPOKEN = [
    'magicLabEn.welcome', 'magicLab.bookHint', 'magicLab.locked',
    'magicLabEn.caseLower', 'magicLabEn.caseUpper', 'magicLabEn.soundLetter', 'magicLabEn.beginListen',
    'magicLabEn.beginAlone', 'magicLabEn.beginSound', 'magicLabEn.endLetter', 'magicLabEn.vowelPicture',
    'magicLabEn.middleVowel', 'magicLabEn.vowelSound', 'magicLabEn.blend', 'magicLabEn.family', 'magicLab.wordPicture',
    'magicLabEn.wordListen', 'magicLabEn.digraphPicture', 'magicLabEn.digraphBottle', 'magicLabEn.hfwListen',
    'magicLab.sentence',
    'magicLabEn.teachCase', 'magicLabEn.teachCaseTogether', 'magicLabEn.teachSounds', 'magicLabEn.teachBegin',
    'magicLabEn.teachEnd', 'magicLabEn.teachVowels', 'magicLabEn.teachBlend', 'magicLabEn.teachFamilies',
    'magicLab.teachWords', 'magicLabEn.teachDigraphs', 'magicLabEn.teachTh', 'magicLabEn.teachHfw',
    'magicLabEn.teachHfwTricky', 'magicLabEn.teachMagicE', 'magicLabEn.teachTeams', 'magicLabEn.teachOo',
    'magicLabEn.teachR', 'magicLabEn.teachLonger', 'magicLab.teachSentences', 'magicLab.teachChallenge',
    'magicLab.teachYourTurn',
]
HEBREW_TOPICS = ['magicLab.topicA', 'magicLab.topicI', 'magicLab.topicO', 'magicLab.topicE', 'magicLab.topicU',
                 'magicLab.topicMixed', 'magicLab.topicPotions', 'magicLab.topicDagesh', 'magicLab.topicShva',
                 'magicLab.topicShin', 'magicLab.topicWords', 'magicLab.topicSentences', 'magicLab.topicChallenge']
ENGLISH_TOPICS = ['magicLabEn.topicCase', 'magicLabEn.topicSounds', 'magicLabEn.topicBegin', 'magicLabEn.topicEnd',
                  'magicLabEn.topicVowels', 'magicLabEn.topicBlend', 'magicLabEn.topicFamilies', 'magicLab.topicWords',
                  'magicLabEn.topicDigraphs', 'magicLabEn.topicHfw', 'magicLabEn.topicMagicE', 'magicLabEn.topicTeams',
                  'magicLabEn.topicR', 'magicLab.topicSentences', 'magicLab.topicChallenge']
LEVELS = range(2, 6)  # "עליתם לרמה N!": the reading topics' levels 2 to 5


def unit_texts(hebrew, english, topics, next_alone):
    """MagicLabGame.showUnitEnd: [encouragement] and what comes next, as one text (LabVoice.unitSpeech)."""
    def fill(catalog_key, value):
        return re.sub(r'%(\d+\$)?(lld|@)', str(value), hebrew(catalog_key), count=1)

    def fill_english(catalog_key, value):
        return re.sub(r'%(\d+\$)?(lld|@)', str(value), english(catalog_key), count=1)

    nexts = [(hebrew('magicLab.challengeWon'), english('magicLab.challengeWon')),
             (hebrew(next_alone), english(next_alone)),
             (hebrew('magicLab.unitMore'), english('magicLab.unitMore'))]
    nexts += [(fill('magicLab.levelUp %@', hebrew(t)), fill_english('magicLab.levelUp %@', english(t))) for t in topics]
    nexts += [(fill('magicLab.nextLevel %lld', n), fill_english('magicLab.nextLevel %lld', n)) for n in LEVELS]
    done, done_english = hebrew('magicLab.unitDone'), english('magicLab.unitDone')
    out = [(done, done_english)]
    for text, meaning in nexts:
        out.append((text, meaning))
        out.append((f'{done} {text}', f'{done_english} {meaning}'))
    return out


def lab_said(text):
    """A host line as Hila is told to say it (LAB_SAID, longest first; never inside a {ipa|word} tag)."""
    for written in sorted(LAB_SAID, key=len, reverse=True):
        pieces = re.split(r'(\{[^{}]*\})', text)
        text = ''.join(piece if piece.startswith('{') else
                       re.sub(r'(?<![\w֐-׿])' + re.escape(written) + r'(?![\w֐-׿])',
                              LAB_SAID[written], piece)
                       for piece in pieces)
    return text


def magic_lab_texts(hebrew, english):
    """[(text, record, english, source)]: everything the lab says in Hila's voice. `record` is how it is recorded
    when its clip is new (hebrew_speech.collect keeps a clip that is already there)."""
    out = []
    for spelling, meaning in sounds().items():
        out.append((sound_clip_key(spelling), spelling, meaning, 'magic lab sound'))
    for pointed, picture in lab_words():
        out.append((pointed, content_said(pointed), f'Magic Lab word ({picture})', 'magic lab word'))
    for pointed, scene in lab_sentences():
        out.append((pointed, sentence_said(pointed), f'Magic Lab sentence (picture {scene})', 'magic lab sentence'))
    for keys, topics, next_alone, source in [
        (HEBREW_SPOKEN, HEBREW_TOPICS, 'magicLab.nextAlone', 'magic lab'),
        (ENGLISH_SPOKEN, ENGLISH_TOPICS, 'magicLabEn.nextAlone', 'magic lab (English course)'),
    ]:
        for catalog_key in keys:
            text = hebrew(catalog_key)
            out.append((text, lab_said(text), english(catalog_key), source))
        for text, meaning in unit_texts(hebrew, english, topics, next_alone):
            out.append((text, lab_said(text), meaning, source + ', end of a unit'))
    return out


def catalog_english(strings):
    def english(catalog_key):
        unit = strings.get(catalog_key, {}).get('localizations', {}).get('en', {}).get('stringUnit', {})
        return unit.get('value') or re.sub(r' %.*$', '', catalog_key)
    return english


def check():
    """Self-check against the Swift sources' examples (run: python -I magic_lab.py)."""
    assert sound_clip_key('מָה') == 'magiclab sound מ kamatz ה', sound_clip_key('מָה')
    assert sound_spelling('ת', 'a') == normalize('תָּא')
    assert sound_spelling('כ', 'a', dagesh=True) == normalize('קָה')
    assert sound_spelling('ש', 'i', dot=SIN_DOT) == normalize('סִי')
    assert unicodedata.normalize('NFC', 'a') == 'a'
    print(f'{len(sounds())} sounds, {len(lab_words())} words, {len(lab_sentences())} sentences, '
          f'letters {"".join(sound_letters())}')


if __name__ == '__main__':
    import sys
    sys.stdout.reconfigure(encoding='utf-8')
    check()
