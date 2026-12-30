"""Recorded Hebrew speech for Minik Plus (HebrewRecordedSpeech.swift).

    python tools/hebrew-speech/hebrew_speech.py [--app mathplus] texts
        Lists every Hebrew text the app says (texts.tsv) and checks the phrase keys.
        --app picks the app: plus (Minik Plus, the default) or mathplus (Minik Math Plus,
        Resources/HebrewSpeechMath/HebrewSpeech, texts-mathplus.tsv, recorded-mathplus.json).
        Every command takes it.
    python tools/hebrew-speech/hebrew_speech.py record --voice he-IL-HilaNeural [--dry-run]
        Records the texts that have no clip yet, or whose text or voice changed, into
        Resources/HebrewSpeech, deletes the clips whose text is gone, and writes its
        manifest.json. --dry-run only lists those clips (run it first: an approved clip must
        never be recorded again or deleted). Needs the user environment variables
        AZURE_SPEECH_KEY and AZURE_SPEECH_REGION (an Azure Speech resource), and lameenc.
        `trim` needs miniaudio.
    python tools/hebrew-speech/hebrew_speech.py trim
        Cuts the silent tail off the clips already recorded (record does it for new ones).
    python tools/hebrew-speech/hebrew_speech.py review
        Writes one page to listen to every clip, with the clips inside it, so it can be
        copied anywhere (tools/hebrew-speech/review/index.html; not committed).

A clip is filed under key(text), the rule HebrewRecordedSpeech.key follows in the app. What
is recorded may differ from what the app says: respellings.tsv changes single words
(ת'שובות for תשובות) and overrides.tsv whole texts; the clip stays filed under the app's
text. After changing either, run `record` again: only the changed clips are re-recorded.

Math Plus puts sentences together from its clips (HebrewRecordedSpeech.clipFiles), so its
clips are recorded as PCM and cut close at both ends before they are encoded (needs lameenc).
"""

import argparse
import hashlib
import http.client
import html
import json
import os
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parents[1]
CLIPS = REPO / 'Resources' / 'HebrewSpeech'
CATALOG = REPO / 'Resources' / 'Localization' / 'All' / 'Localizable.xcstrings'
VOCABULARY = REPO / 'Resources' / 'Vocabulary' / 'words-normalized.xml'
ALPHABET = REPO / 'Sources' / 'LanguageLearnContentProvider.swift'
RECORDED = HERE / 'recorded.json'

SEPARATORS = set('.,!?…:;"״“”„()[]-–—־/')
APOSTROPHES = set('׳‘’`´')
# Direction marks: String(localized:) wraps filled-in values in U+2068/U+2069; they are never said.
BIDI_CONTROLS = set('‎‏؜‪‫‬‭‮⁦⁧⁨⁩')


def key(text):
    """HebrewRecordedSpeech.key: no points, punctuation, direction marks or case; one space between words."""
    out, pending_space = [], False
    chars = unicodedata.normalize('NFC', text.lower())
    for index, ch in enumerate(chars):
        if 0x0591 <= ord(ch) <= 0x05C7 and unicodedata.category(ch) == 'Mn':
            continue
        if ch in BIDI_CONTROLS:
            continue
        inside_number = (ch in '.,' and not pending_space and out and '0' <= out[-1] <= '9'
                         and index + 1 < len(chars) and '0' <= chars[index + 1] <= '9')
        if not inside_number and (ch.isspace() or ch in SEPARATORS):
            pending_space = bool(out)
            continue
        if pending_space:
            out.append(' ')
            pending_space = False
        out.append("'" if ch in APOSTROPHES else ch)
    return ''.join(out)


def clip_name(text_key):
    return 'he-' + hashlib.sha1(text_key.encode('utf-8')).hexdigest()[:12] + '.mp3'


# ---- What the app says in Hebrew ----------------------------------------------------------------------------------------

# Interface phrases spoken in Hebrew (catalog keys). Where each is said:
PHRASE_KEYS = {
    # LanguageEncouragementCopy, LanguageWordEncouragement (LanguageFeedbackSoundPlayer.swift)
    'encouragement': [
        'Great game!', 'Success!', 'Great job!', 'Nice!', 'Fun game', 'Awesome!', 'Excellent!', 'Fantastic!',
        'Good!', 'Very nice!', 'Correct', 'Amazing!', 'Keep up the good work!', 'Correct answer!',
        'Brilliant!', 'You are on a streak!', 'You are learning fast!', 'Magnificent!',
    ],
    # LanguageTowerPraise (TowerView.swift)
    'tower': ['Tower complete! A new word is coming next.'],
    # TicTacToeFeedbackCopy (TicTacToeFeedbackPlayer.swift)
    'tic-tac-toe': [
        'Tic Tac Toe — Just for Fun!', 'Pick X or O, or just tap a square to start!', 'You won!',
        'It’s a tie!', 'Tie game!', 'Draw', 'We lost this time. Hope it was fun!', 'A new round begins',
    ],
    # LanguageSoccerView.swift: goals and the match result
    'soccer': ['Goal', 'Minik won!'],
    # MemoryView.swift: languageFlipTwoCardsText's fallback
    'memory': ['Turn over two cards to find a match.'],
    # LetterBridgeGame.swift: the instruction, and the finished bridge before Minik's video
    'letter bridge': [
        'Drag the last letter to the right place on the bridge', 'Well done! You helped Minik finish the bridge!',
    ],
    # SyllablesGame.speakWord (SyllablesSpeech.sayInterface): the instruction, level 1 and from level 2
    'syllables': ['syllables.instruction.guided', 'syllables.instruction.alone'],
    # PictureGameSession.roundSpeech (Sources/PictureGames): each picture game's instruction, said when the game
    # opens and with the speaker button
    'picture games': [
        'pictureGames.rhymes.instruction', 'pictureGames.opposites.instruction', 'pictureGames.oddOneOut.instruction',
    ],
    # Learning Progress (Android lp_focus_done, a560ac0): said when a focused round from a suggestion's Practice
    # ends (Catch the Letters' FOCUS_END panel; the Catch port plays it).
    'learning progress': ['learningProgress.focus_done'],
}

# LanguageSoccerView.soccerIntroductionText: these lines, then the closing line, one per line.
SOCCER_INTRODUCTION = [
    'Drag the letters in the correct order to spell the word shown.',
    'Try to score a goal against Minik with each letter.',
    'Correct letter + goal = 1 point for you!',
    'Wrong letter + no goal = 1 point for Minik!',
    'Tap Start to begin. Good luck!',
]

# Hebrew said as written in the code, with no catalog key.
FIXED_HEBREW = {
    'memory': 'לחצו על משבצת כדי להפוך אותה',            # MemoryView.speakLanguageIntroductionIfNeeded
    'menu': 'בחרו תרגול כדי להתחיל',                     # LanguageMenuAndroidText.selectScreenVoice
}
FIXED_ENGLISH = {'memory': 'Tap a tile to turn it over', 'menu': 'Choose a practice to start'}

# The picture games' words that the word catalogue lacks (Sources/PictureGames/PictureGameBanks.swift): said alone
# as a card's word to a child who learns Hebrew (PictureGameSession). word -> (recording or None for plain, English).
PICTURE_GAME_WORDS = {
    'לול': ('{lul|לול}', 'chicken coop'),
    'ברוקולי': ('{ˈbʁo.ko.li|ברוקולי}', 'broccoli'),
    'גמל': (None, 'camel'),
    'חבית': (None, 'barrel'),
    'כפית': (None, 'teaspoon'),
    'מעיל': (None, 'coat'),
    'דובדבנים': ('{duv.de.va.ˈnim|דובדבנים}', 'cherries'),  # duv-de-va-NIM (owner 2026-12-19: Hila said duv-dva-nim)
    'סוכריות': ('{su.ka.ʁi.ˈjot|סוכריות}', 'candies'),     # su-ka-ri-YOT, מלרע (owner 2026-12-19: "מלעיל מלרע")
    'צבעים': (None, 'crayons'),
    'קטן': (None, 'small'),
    'ארוך': (None, 'long'),
    'נקי': (None, 'clean'),
    'מלוכלך': (None, 'dirty'),
    'דולק': (None, '(the light is) on'),
    'חם': ('{χam|חם}', 'hot'),
    'קר': ('{kaʁ|קר}', 'cold'),
    'מלא': ('{ma.ˈle|מלא}', 'full'),
    'ריק': ('{ʁek|ריק}', 'empty'),
    'קצר': ('{ka.ˈtsaʁ|קצר}', 'short'),
    'פתוח': ('{pa.ˈtu.aχ|פתוח}', 'open'),
    'סגור': ('{sa.ˈguʁ|סגור}', 'closed'),
    'מהר': ('{ma.ˈheʁ|מהר}', 'fast'),
    'לאט': ('לְאַט', 'slow'),
    'הרבה': ('{haʁ.ˈbe|הרבה}', 'many'),
    'מעט': ('מְעַט', 'few'),
    'כבוי': ('כָּבוּי', '(the light is) off'),
    # Opposites, 25 more pairs (2026-12-30): every word with its stress (rules 6d: a word alone is never safe plain).
    'רטוב': (None, 'wet'),  # plain: ra-TOV; IPA and points stressed RA (speech-to-text: "רע, טוב")
    'יבש': ('{ja.ˈveʃ|יבש}', 'dry'),
    'ער': ('{ˈeʁ|ער}', 'awake'),
    'ישן': ('{ja.ˈʃen|ישן}', 'asleep (not ya-SHAN, old)'),
    'קיץ': (None, 'summer'),  # the clip the app already has (another screen says it too)
    'חורף': (None, 'winter'),  # the clip the app already has (another screen says it too)
    'רועש': ('{ʁo.ˈeʃ|רועש}', 'loud'),
    'שקט': ('{ʃa.ˈket|שקט}', 'quiet (not SHE-ket, silence)'),
    'שמשי': ('{ʃim.ˈʃi|שמשי}', 'sunny'),
    'גשום': ('{ga.ˈʃum|גשום}', 'rainy'),
    'כבד': ('{ka.ˈved|כבד}', 'heavy'),
    'קל': ('{kal|קל}', 'light (not heavy)'),
    'בפנים': (None, 'inside'),  # the clip the app already has (another screen says it too)
    'בחוץ': (None, 'outside'),  # the clip the app already has (another screen says it too)
    'קשה': ('{ka.ˈʃe|קשה}', 'hard'),
    'רך': ('{ʁaχ|רך}', 'soft'),
    'עבה': ('{a.ˈve|עבה}', 'thick'),
    'דק': ('{dak|דק}', 'thin'),
    'גבוה': ('{ga.ˈvo.a|גבוה}', 'high'),
    'נמוך': ('{na.ˈmuχ|נמוך}', 'low'),
    'מעל': ('{me.ˈal|מעל}', 'over (not MA-al, betrayal)'),
    'מתחת': (None, 'under'),  # the clip the app already has (another screen says it too)
    'יושב': ('{jo.ˈʃev|יושב}', 'sitting'),
    'עומד': ('{o.ˈmed|עומד}', 'standing'),
    'שלם': ('{ʃa.ˈlem|שלם}', 'whole (not shi-LEM, paid)'),
    'שבור': ('{ʃa.ˈvuʁ|שבור}', 'broken'),
    'מתוק': ('{ma.ˈtok|מתוק}', 'sweet'),
    'חמוץ': ('{χa.ˈmuts|חמוץ}', 'sour'),
    'צוחק': ('{tso.ˈχek|צוחק}', 'laughing'),
    'בוכה': ('{bo.ˈχe|בוכה}', 'crying'),
    'רחב': ('{ʁa.ˈχav|רחב}', 'wide (not RO-chav, width)'),
    'צר': ('{tsaʁ|צר}', 'narrow'),
    'קרוב': (None, 'near (not krov, a relative)'),  # the clip the app already has (another screen says it too)
    'רחוק': (None, 'far'),  # the clip the app already has (another screen says it too)
    'לבד': ('{le.ˈvad|לבד}', 'alone'),
    'ביחד': (None, 'together'),  # the clip the app already has (another screen says it too)
    'דוחף': ('{do.ˈχef|דוחף}', 'pushing'),
    'מושך': ('{mo.ˈʃeχ|מושך}', 'pulling'),
    'צף': ('{tsaf|צף}', 'floating'),
    'שוקע': ('{ʃo.ˈke.a|שוקע}', 'sinking'),
    'מסודר': ('{me.su.ˈdaʁ|מסודר}', 'tidy'),
    'מבולגן': ('{me.vul.ˈgan|מבולגן}', 'messy'),
    'ישר': ('{ja.ˈʃaʁ|ישר}', 'straight (not YO-sher, honesty)'),
    'עקום': ('{a.ˈkum|עקום}', 'bent'),
    'טרי': ('{ta.ˈʁi|טרי}', 'fresh'),
    'רקוב': ('{ʁa.ˈkuv|רקוב}', 'rotten'),
    'בריא': ('{ba.ˈʁi|בריא}', 'healthy'),
    'חולה': ('{χo.ˈle|חולה}', 'sick'),
    'צעיר': ('{tsa.ˈiʁ|צעיר}', 'young'),
    'זקן': ('{za.ˈken|זקן}', 'old (not za-KAN, a beard)'),
}

# LearningSpeechPlayer.enqueuePracticeEncouragement: "<run> correct answers in a row" from 3 on.
STREAK_RUNS = range(3, 51)

# A lone letter is said by name. Pointed, so the voice cannot guess (אלף is also "thousand");
# בית, גימל, טית, למד and תו as the owner chose them by ear (2026-10-28).
LETTER_NAMES = {
    # Owner, 2026-11-07: Da-let, Hey, Yod, Pey (and Pey sofit), Shin (not Shi-yen).
    'א': 'אָלֶף', 'ב': 'בֵּת', 'ג': 'גימל', 'ד': '{ˈda.let|דלת}', 'ה': 'הֵי', 'ו': 'וָו', 'ז': 'זַיִן',
    'ח': 'חֵית', 'ט': 'טֵת', 'י': 'יוֹד', 'כ': 'כָּף', 'ל': '{ˈlamed|לָמֵד}', 'מ': 'מֵם', 'נ': 'נוּן',
    'ס': 'סָמֶךְ', 'ע': 'עַיִן', 'פ': 'פֵּי', 'צ': 'צָדִי', 'ק': 'קוּף', 'ר': 'רֵישׁ', 'ש': '{ʃin|שין}',
    'ת': '{tav|תָּיו}',
}
FINAL_LETTERS = {'ך': 'כ', 'ם': 'מ', 'ן': 'נ', 'ף': 'פ', 'ץ': 'צ'}

# LanguageVocabularyCatalogLoader.legacyHebrewSpeechText: said instead of the Hebrew word.
LEGACY_SPEECH = {'fruits_kiwi': 'Kiwi'}

# ---- Toy Store (Sources/ToyStore): every Hebrew sentence it can say ------------------------------------------------------
# ToyStoreSpeech (ToyStoreCopy.swift) says each sentence as its own utterance. A sentence that has a finite, small set of
# texts is recorded whole (a clause is one recording). The order list ("שתי בובות ושלוש מכוניות.", "A, B וC.") and the
# wrong payment ("בחרתם X, החבילה עולה Y.") have too many combinations: they are said from parts cut out of whole
# sentences (TOY_STORE_PARTS_FILE, made by _work/ios-speech-20261211/toy_store_parts.py), filed under keys of their own
# ("toystore list end ושלוש מכוניות"), so a part never stands in for the same words said alone; the game asks for them
# by key (ToyStoreSpeech.listClipKeys). ToyStoreSpeechTests checks that every sentence finds its clips.
# Mirrors ToyStoreToys.all, ToyStoreHebrewNumbers and ToyStoreRules.level (ToyStoreRules.swift).
TOY_STORE_TOYS = [  # (id, one, many, masculine)
    ('doll', 'בובה', 'בובות', False), ('car', 'מכונית', 'מכוניות', False), ('teddy', 'דובי', 'דובים', True),
    ('ball', 'כדור', 'כדורים', True), ('train', 'רכבת', 'רכבות', False), ('block', 'קובייה', 'קוביות', False),
    ('robot', 'רובוט', 'רובוטים', True), ('duck', 'ברווז', 'ברווזים', True), ('drum', 'תוף', 'תופים', True),
    ('boat', 'סירה', 'סירות', False),
]
TOY_STORE_FEMININE = ['', 'אחת', 'שתיים', 'שלוש', 'ארבע', 'חמש', 'שש', 'שבע', 'שמונה', 'תשע', 'עשר', 'אחת עשרה',
                      'שתים עשרה', 'שלוש עשרה', 'ארבע עשרה', 'חמש עשרה', 'שש עשרה', 'שבע עשרה', 'שמונה עשרה', 'תשע עשרה']
TOY_STORE_MASCULINE = ['', 'אחד', 'שניים', 'שלושה', 'ארבעה', 'חמישה']
TOY_STORE_TENS = ['', '', 'עשרים', 'שלושים']
TOY_STORE_SMALL, TOY_STORE_TEN = (1, 2, 3, 4, 5), (1, 2, 3, 4, 5, 10)
# level -> (kinds in the order, most of one toy, lowest price, highest price, coin slots, coins). Level 7 is change:
# a price of 5 to 19, Minik pays 10 or 20, and the child gives one coin of TOY_STORE_TEN.
TOY_STORE_LEVELS = {1: (1, 3, 2, 5, 2, TOY_STORE_SMALL), 2: (2, 3, 2, 10, 2, TOY_STORE_SMALL),
                    3: (2, 5, 3, 10, 3, TOY_STORE_SMALL), 4: (3, 5, 5, 15, 3, TOY_STORE_SMALL),
                    5: (3, 5, 5, 15, 3, TOY_STORE_SMALL), 6: (3, 5, 11, 20, 3, TOY_STORE_TEN)}
TOY_STORE_CHANGE_PRICES, TOY_STORE_PAID_WITH = (5, 19), (10, 20)

# How Hila is told to say the store's words (rules.md; trying: not on a check page yet, so not in respellings.tsv).
TOY_STORE_SAID = {
    'עזרו': '{ʔiz.ˈʁu|עזרו}',                  # the imperative iz-RU ("help!"), not az-RU ("they helped")
    'הכניסו': 'הַכְנִיסוּ',                     # hif'il imperative: vowel marks (Hach-ni-SU), as הַקְשִׁיבוּ / הַחְלִיקוּ
    # into the basket: la-SAL (owner 2026-12-16: "La-sal, not Le-sal: a specific basket"). Hila shortens a pretonic "la" to
    # "lə" for לַסַּל, {la.ˈsal} and every other marking (her "לסל." alone too); a doubled a keeps it a short full "a" (~80 ms).
    'לסל': '{laa.ˈsal|לסל}',
    'ספרתם': '{sfaʁ.ˈtem|ספרתם}',              # you counted (sfar-TEM), not סיפרתם (you told)
    'עולה': '{ʔo.ˈla|עולה}',                   # the package (feminine) costs: o-LA, not o-LE
    'מיניק צריך': '{ˈmi.nɪk tsa.ˈʁiχ|מיניק צריך}',  # the name inside a sentence, like the approved {ˈmi.nɪk ʔo.ˈtseʁ}
    'דובי': '{ˈdu.bi|דובי}', 'ודובי': '{ve.ˈdu.bi|ודובי}',  # DU-bi (rules.md 6b)
    'וכדור': '{ve.ka.ˈduʁ|וכדור}',             # ve-ka-DUR as said every day (Hila said the formal ve-cha-DUR)
    'תופים': '{tu.ˈpim|תופים}',                # drums: tu-PIM (תֻּפִּים)
    'עשר': '{ˈʔe.seʁ|עשר}',                    # feminine 10, E-ser, as approved on the website's bus
    'שמונה': '{ʃmo.ˈne|שמונה}',                # feminine 8, shmo-NE
    # The feminine teens: one word, one stress, X-esRE (website page 4, approved).
    'אחת עשרה': '{ʔa.χat.es.ˈʁe|אחת עשרה}', 'שתים עשרה': '{ʃtejm.es.ˈʁe|שתים עשרה}',
    'שלוש עשרה': '{ʃloʃ.es.ˈʁe|שלוש עשרה}', 'ארבע עשרה': '{ʔaʁ.ba.es.ˈʁe|ארבע עשרה}',
    'חמש עשרה': '{χa.meʃ.es.ˈʁe|חמש עשרה}', 'שש עשרה': '{ʃeʃ.es.ˈʁe|שש עשרה}',
    'שבע עשרה': '{ʃva.es.ˈʁe|שבע עשרה}', 'שמונה עשרה': '{ʃmo.ne.es.ˈʁe|שמונה עשרה}', 'תשע עשרה': '{tʃa.es.ˈʁe|תשע עשרה}',
    # Before שווה Hila swallowed the a of shva-esRE and tsha-esRE ("shvesre", "tshesre"; owner 2026-12-19: "not good");
    # a doubled a keeps it (recognizer: tʃ-v-aɪ-s-r-e). At the end ("החבילה עולה שבע עשרה.") the plain tag is approved.
    # "X פחות Y שווה Z" is the masculine sha-VE (rules.md 3); after a feminine teen Hila said sha-VA (owner 2026-12-19:
    # "שווה male, not Sha-va"). Only after these four: the plain שווה was approved after חמש עשרה, עשר and every 10 - N.
    'שש עשרה שווה': '{ʃeʃ.es.ˈʁe|שש עשרה} {ʃa.ˈve|שווה}', 'שבע עשרה שווה': '{ʃvaa.es.ˈʁe|שבע עשרה} {ʃa.ˈve|שווה}',
    'שמונה עשרה שווה': '{ʃmo.ne.es.ˈʁe|שמונה עשרה} {ʃa.ˈve|שווה}', 'תשע עשרה שווה': '{tʃaa.es.ˈʁe|תשע עשרה} {ʃa.ˈve|שווה}',
}
# The store's sentences with no placeholder (catalog keys), recorded whole.
TOY_STORE_FIXED = ['toyStore.help', 'toyStore.place', 'toyStore.tapCoins', 'toyStore.onlyOrder', 'toyStore.rightCount',
                   'toyStore.wellDone', 'toyStore.tapChange']
TOY_STORE_ENGLISH = {
    'toyStore.help': 'Help Minik prepare an order!', 'toyStore.place': 'Put the right amount in the basket.',
    'toyStore.tapCoins': 'Tap the right coins to pay.', 'toyStore.onlyOrder': 'Only the toys in the order go in the basket.',
    'toyStore.rightCount': 'You counted right!', 'toyStore.wellDone': 'Well done! You helped Minik pay for the package!',
    'toyStore.tapChange': 'How much change should Minik get? Tap the right coin.',
}
# Parts: key -> how it is recorded ("✂start-end/lead,tail/wav✂<whole sentence>"), from toy-store-parts.tsv.
TOY_STORE_PARTS_FILE = 'toy-store-parts.tsv'


def toy_store_number(n):
    """ToyStoreHebrewNumbers.counting: the feminine counting form (prices, coins, sums)."""
    if 1 <= n <= 19:
        return TOY_STORE_FEMININE[n]
    return TOY_STORE_TENS[n // 10] + ('' if n % 10 == 0 else ' ו' + TOY_STORE_FEMININE[n % 10])


def toy_store_phrase(n, toy):
    """ToyStoreHebrewNumbers.withNoun: "מכונית אחת", "שתי בובות", "שלושה דובים"."""
    _, one, many, masculine = toy
    if n == 1:
        return one + ' ' + ('אחד' if masculine else 'אחת')
    if n == 2:
        return ('שני' if masculine else 'שתי') + ' ' + many
    return (TOY_STORE_MASCULINE[n] if masculine else TOY_STORE_FEMININE[n]) + ' ' + many


def toy_store_phrases():
    """Every order phrase (1 to 5 of each toy) with its English."""
    return [(toy_store_phrase(n, toy), f'{n} {toy[0]}') for toy in TOY_STORE_TOYS for n in range(1, 6)]


def toy_store_sums(slots, coins):
    sums = {0}
    for _ in range(slots):
        sums |= {s + c for s in sums for c in coins}
    return sums - {0}


def toy_store_wrong_payments():
    """(given, price) of every wrong Pay at levels 1-6: "בחרתם {given}, החבילה עולה {price}."."""
    pairs = set()
    for kinds, most, low, high, slots, coins in TOY_STORE_LEVELS.values():
        sums = toy_store_sums(slots, coins)
        for price in range(low, high + 1):
            if price in sums:
                pairs |= {(given, price) for given in sums if given != price}
    return sorted(pairs)


def toy_store_change_rounds():
    """(price, paid) of every change round: the change is one coin (ToyStoreRules.changeOptions)."""
    low, high = TOY_STORE_CHANGE_PRICES
    return [(paid - coin, paid) for paid in TOY_STORE_PAID_WITH for coin in TOY_STORE_TEN
            if coin < paid and low <= paid - coin <= high]


def toy_store_said(text):
    return respell(text, TOY_STORE_SAID)


def toy_store_part_keys():
    """key -> English of every part the store asks for (ToyStoreSpeech.listClipKeys, spokenWrongPayment)."""
    keys = {}
    for phrase, english in toy_store_phrases():
        keys[f'toystore list before and {phrase}'] = f'"{english}" first of two kinds (before "and")'
        keys[f'toystore list before comma {phrase}'] = f'"{english}" first of three kinds (up to the comma)'
        keys[f'toystore list middle {phrase}'] = f'"{english}" second of three kinds'
        keys[f'toystore list end ו{phrase}'] = f'"and {english}." last kind of the order'
    givens = sorted({given for given, _ in toy_store_wrong_payments()})
    prices = sorted({price for _, price in toy_store_wrong_payments()})
    for given in givens:
        keys[f'toystore wrong pay chose בחרתם {toy_store_number(given)}'] = f'You chose {given}, (first half)'
    for price in prices:
        keys[f'toystore wrong pay costs החבילה עולה {toy_store_number(price)}'] = f'the package costs {price}. (after the comma)'
    return keys


# Clap the Syllables (Sources/Syllables/SyllablesRules.swift, SyllablesWords.hebrewSpeech): each part of a word
# said on its own, filed under "syllables part <sound>" (SyllablesWord.partClipKey). One syllable each, in IPA
# (as the approved {dag|דג}, {dov|דב}, {ʔez|עז}: ʁ for ר, χ for ח and a soft כ, ʃ for ש, j for י, ʔ before a
# vowel that starts a closed part); a vowel alone with the approved points (rules.md: אִי, אוֹ, אוּ; אָה is new).
# The words' own clips are the vocabulary's (already recorded).
SYLLABLES_PARTS = {
    'ke': ('{ke|כֶּ}', 'dog כֶּ-לֶב part 1; train רַ-כֶּ-בֶת part 2'),
    'lev': ('{lev|לֶב}', 'dog כֶּ-לֶב part 2'),
    'cha': ('{χa|חָ}', 'cat חָ-תוּל part 1; window חַ-לּוֹן part 1; pig חֲ-זִיר part 1'),
    'tul': ('{tul|תוּל}', 'cat חָ-תוּל part 2'),
    'ka': ('{ka|כַּ}', 'ball כַּ-דּוּר part 1; avocado אָ-בוֹ-קָ-דוֹ part 3'),
    'dur': ('{duʁ|דּוּר}', 'ball כַּ-דּוּר part 2'),
    'ba': ('{ba|בַּ}', 'balloon בַּ-לּוֹן part 1; house בַּ-יִת part 1; banana בָּ-נָ-נָה part 1'),
    'lon': ('{lon|לּוֹן}', 'balloon בַּ-לּוֹן part 2; window חַ-לּוֹן part 2'),
    'ge': ('{ge|גֶּ}', 'carrot גֶּ-זֶר part 1'),
    'zer': ('{zeʁ|זֶר}', 'carrot גֶּ-זֶר part 2'),
    'li': ('{li|לִי}', 'lemon לִי-מוֹן part 1'),
    'mon': ('{mon|מוֹן}', 'lemon לִי-מוֹן part 2'),
    'ar': ('{ʔaʁ|אַר}', 'rabbit אַר-נָב part 1; lion אַרְ-יֵה part 1'),
    'nav': ('{nav|נָב}', 'rabbit אַר-נָב part 2'),
    'zeb': ('{zeb|זֶבְּ}', 'zebra זֶבְּ-רָה part 1'),
    'ra': ('{ʁa|רָה}', 'zebra זֶבְּ-רָה part 2; boat סִי-רָה part 2; cow פָּ-רָה part 2; castle טִי-רָה part 2; train רַ-כֶּ-בֶת part 1'),
    'na': ('{na|נָ}', 'tiger נָ-מֵר part 1; snake נָ-חָשׁ part 1; banana בָּ-נָ-נָה part 2; banana בָּ-נָ-נָה part 3; pineapple אֲ-נָ-נָס part 2; bicycle אוֹ-פַ-נַּ-יִם part 3'),
    'mer': ('{meʁ|מֵר}', 'tiger נָ-מֵר part 2'),
    'man': ('{man|מַנְ}', 'mango מַנְ-גּוֹ part 1'),
    'go': ('{go|גּוֹ}', 'mango מַנְ-גּוֹ part 2'),
    'ki': ('{ki|קִי}', 'kiwi קִי-וִי part 1; chair כִּ-סֵּא part 1; violin כִּ-נּוֹר part 1'),
    'vi': ('{vi|וִי}', 'kiwi קִי-וִי part 2'),
    'ro': ('{ʁo|רוֹ}', 'robot רוֹ-בּוֹט part 1'),
    'bot': ('{bot|בּוֹט}', 'robot רוֹ-בּוֹט part 2'),
    'pi': ('{pi|פִּי}', 'pizza פִּי-צָה part 1'),
    'tsa': ('{tsa|צָה}', 'pizza פִּי-צָה part 2'),
    'sha': ('{ʃa|שָׁ}', 'clock שָׁ-עוֹן part 1'),
    'on': ('{ʔon|עוֹן}', 'clock שָׁ-עוֹן part 2'),
    'se': ('{se|סֵ}', 'book סֵ-פֶר part 1; chair כִּ-סֵּא part 2'),
    'fer': ('{feʁ|פֶר}', 'book סֵ-פֶר part 2'),
    'shul': ('{ʃul|שֻׁלְ}', 'table שֻׁלְ-חָן part 1'),
    'chan': ('{χan|חָן}', 'table שֻׁלְ-חָן part 2'),
    'si': ('{si|סִי}', 'boat סִי-רָה part 1'),
    'ach': ('{ʔaχ|עַכְ}', 'mouse עַכְ-בָּר part 1'),
    'bar': ('{baʁ|בָּר}', 'mouse עַכְ-בָּר part 2; duck בַּרְ-וָז part 1'),
    'ye': ('{je|יֵה}', 'lion אַרְ-יֵה part 2'),
    'chash': ('{χaʃ|חָשׁ}', 'snake נָ-חָשׁ part 2'),
    'pa': ('{pa|פָּ}', 'cow פָּ-רָה part 1; pencil עִ-פָּ-רוֹן part 2; papaya פַּ-פָּא-יָה part 1; papaya פַּ-פָּא-יָה part 2'),
    'vaz': ('{vaz|וָז}', 'duck בַּרְ-וָז part 2'),
    'ko': ('{ko|כּוֹ}', 'star כּוֹ-כָב part 1; chocolate שׁוֹ-קוֹ-לָד part 2'),
    'chav': ('{χav|כָב}', 'star כּוֹ-כָב part 2'),
    'she': ('{ʃe|שֶׁ}', 'sun שֶׁ-מֶשׁ part 1'),
    'mesh': ('{meʃ|מֶשׁ}', 'sun שֶׁ-מֶשׁ part 2'),
    'u': ('אוּ', 'cake עוּ-גָה part 1; cookie עוּ-גִ-יָּה part 1'),
    'ga': ('{ga|גָה}', 'cake עוּ-גָה part 2'),
    'shu': ('{ʃu|שׁוּ}', 'fox שׁוּ-עָל part 1'),
    'al': ('{ʔal|עָל}', 'fox שׁוּ-עָל part 2'),
    'de': ('{de|דֶּ}', 'door דֶּ-לֶת part 1'),
    'let': ('{let|לֶת}', 'door דֶּ-לֶת part 2'),
    'mi': ('{mi|מִ}', 'bed מִ-טָּה part 1'),
    'ta': ('{ta|טָּה}', 'bed מִ-טָּה part 2; alligator תַּ-נִּין part 1; orange תַּ-פּוּז part 1'),
    'yit': ('{jit|יִת}', 'house בַּ-יִת part 2'),
    'ti': ('{ti|טִי}', 'castle טִי-רָה part 1'),
    'bak': ('{bak|בַּקְ}', 'bottle בַּקְ-בּוּק part 1'),
    'buk': ('{buk|בּוּק}', 'bottle בַּקְ-בּוּק part 2'),
    'nin': ('{nin|נִּין}', 'alligator תַּ-נִּין part 2'),
    'puz': ('{puz|פּוּז}', 'orange תַּ-פּוּז part 2'),
    'mach': ('{maχ|מַחְ}', 'computer מַחְ-שֵׁב part 1'),
    'shev': ('{ʃev|שֵׁב}', 'computer מַחְ-שֵׁב part 2'),
    'zir': ('{ziʁ|זִיר}', 'pig חֲ-זִיר part 2'),
    'kiv': ('{kiv|כִּבְ}', 'sheep כִּבְ-שָׂה part 1'),
    'sa': ('{sa|שָׂה}', 'sheep כִּבְ-שָׂה part 2'),
    'nor': ('{noʁ|נּוֹר}', 'violin כִּ-נּוֹר part 2'),
    'dol': ('{dol|דּוֹלְ}', 'dolphin דּוֹלְ-פִין part 1'),
    'fin': ('{fin|פִין}', 'dolphin דּוֹלְ-פִין part 2'),
    'a': ('אָה', 'pear אַ-גָּס part 1; pineapple אֲ-נָ-נָס part 1; avocado אָ-בוֹ-קָ-דוֹ part 1'),
    'gas': ('{gas|גָּס}', 'pear אַ-גָּס part 2'),
    'sho': ('{ʃo|שׁוֹ}', 'chocolate שׁוֹ-קוֹ-לָד part 1'),
    'lad': ('{lad|לָד}', 'chocolate שׁוֹ-קוֹ-לָד part 3'),
    'i': ('אִי', 'pencil עִ-פָּ-רוֹן part 1'),
    'ron': ('{ʁon|רוֹן}', 'pencil עִ-פָּ-רוֹן part 3'),
    'ken': ('{ken|קֶנְ}', 'kangaroo קֶנְ-גּוּ-רוּ part 1'),
    'gu': ('{gu|גּוּ}', 'kangaroo קֶנְ-גּוּ-רוּ part 2'),
    'ru': ('{ʁu|רוּ}', 'kangaroo קֶנְ-גּוּ-רוּ part 3'),
    'nas': ('{nas|נָס}', 'pineapple אֲ-נָ-נָס part 3'),
    'ya': ('{ja|יָה}', 'papaya פַּ-פָּא-יָה part 3; cookie עוּ-גִ-יָּה part 3; television טֶ-לֶ-וִיזְ-יָה part 4; tomato עַגְ-בָ-נִ-יָּה part 4'),
    'vet': ('{vet|בֶת}', 'train רַ-כֶּ-בֶת part 3'),
    'o': ('אוֹ', 'bus אוֹ-טוֹ-בּוּס part 1; bicycle אוֹ-פַ-נַּ-יִם part 1'),
    'to': ('{to|טוֹ}', 'bus אוֹ-טוֹ-בּוּס part 2'),
    'bus': ('{bus|בּוּס}', 'bus אוֹ-טוֹ-בּוּס part 3'),
    'gi': ('{gi|גִ}', 'cookie עוּ-גִ-יָּה part 2'),
    'vo': ('{vo|בוֹ}', 'avocado אָ-בוֹ-קָ-דוֹ part 2'),
    'do': ('{do|דוֹ}', 'avocado אָ-בוֹ-קָ-דוֹ part 4'),
    'te': ('{te|טֶ}', 'television טֶ-לֶ-וִיזְ-יָה part 1'),
    'le': ('{le|לֶ}', 'television טֶ-לֶ-וִיזְ-יָה part 2'),
    'viz': ('{viz|וִיזְ}', 'television טֶ-לֶ-וִיזְ-יָה part 3'),
    'fa': ('{fa|פַ}', 'bicycle אוֹ-פַ-נַּ-יִם part 2'),
    'yim': ('{jim|יִם}', 'bicycle אוֹ-פַ-נַּ-יִם part 4'),
    'ag': ('{ʔag|עַגְ}', 'tomato עַגְ-בָ-נִ-יָּה part 1'),
    'va': ('{va|בָ}', 'tomato עַגְ-בָ-נִ-יָּה part 2'),
    'ni': ('{ni|נִ}', 'tomato עַגְ-בָ-נִ-יָּה part 3'),
}


def syllables_part_keys():
    """key -> (recording, English) of every part sound Clap the Syllables says (SyllablesSpeech.sayPart)."""
    return {f'syllables part {sound}': (record, f'syllable "{sound}" alone: {where}')
            for sound, (record, where) in SYLLABLES_PARTS.items()}


def toy_store_texts(hebrew):
    """[(text, record, english)]: every whole sentence the store says, as recorded."""
    out = [(hebrew(k), toy_store_said(hebrew(k)), TOY_STORE_ENGLISH[k]) for k in TOY_STORE_FIXED]
    n = toy_store_number

    def fill(catalog_key, *values):
        text = hebrew(catalog_key)
        for i, value in enumerate(values, 1):
            text = text.replace(f'%{i}$@', value)
        return text

    for price in range(2, 21):  # ToyStoreSpeech.instruction, paying (levels 1-6: prices 2 to 20)
        text = fill('toyStore.costs %@', n(price))
        out.append((text, toy_store_said(text), f'The package costs {price}.'))
    for price, paid in toy_store_change_rounds():  # level 7's instruction, before toyStore.tapChange
        text = fill('toyStore.paidWith %@ %@', n(paid), n(price))
        out.append((text, toy_store_said(text), f'Minik paid {paid}. The package costs {price}.'))
        for coin in TOY_STORE_TEN:  # a wrong change coin: counted up from the price
            if price + coin != paid:
                text = fill('toyStore.wrongChange %@ %@ %@ %@', n(price), n(coin), n(price + coin), n(paid))
                out.append((text, toy_store_said(text), f'{price} and {coin} make {price + coin}, not {paid}.'))
        text = fill('toyStore.changeRight %@ %@ %@', n(paid), n(price), n(paid - price))
        out.append((text, toy_store_said(text), f'{paid} minus {price} equals {paid - price}. Well done!'))
        # The same subtraction without the praise, with the encouragement messages off (Android a4bbf98).
        text = fill('toyStore.changeEquation %@ %@ %@', n(paid), n(price), n(paid - price))
        out.append((text, toy_store_said(text), f'{paid} minus {price} equals {paid - price}.'))
    for phrase, english in toy_store_phrases():  # an order line tapped (and a one-kind order), and a wrong Done
        out.append((phrase, toy_store_said(phrase), english))
        text = fill('toyStore.need %@', phrase)
        out.append((text, toy_store_said(text), f'You need {english}.'))
    return out


# ---- The plus-catch games (Sources/SequenceBridge, Sources/BigSmallEqual, Sources/CatchGame), 2026-12-19 ----------------
# Android Minik Plus 1.21-1.25. Each sentence is said whole (one clip). How Hila is told to say their words (rules.md;
# trying: not on a check page yet, so not in respellings.tsv). The owner's decisions on Android's voice rounds
# (60be866 ... 73c1a3a) are taken over where they are about the word, not about Google's voice.
PLUS_CATCH_SAID = {
    'גררו': '{ɡʁʁe.ˈʁu|גררו}',                 # gre-RU with both R's, as the approved Letter Bridge clip (page 4)
    'למקום': 'לַמָּקוֹם',                        # la-ma-KOM: "המקום שלו" is definite (the Letter Bridge override)
    'בגשר': 'בַּגשר',                            # ba-GE-sher at the end, only the ב pointed (Letter Bridge, approved)
    'חסר': 'חָסֵר', 'חסרה': 'חֲסֵרָה', 'חסרים': 'חֲסֵרִים',  # missing: cha-SER (not CHE-ser "lack")
    'חסרות': 'חֲסֵרוֹת',                         # cha-se-ROT (the owner on Android, fc2ac27)
    'הסדרה': 'הַסִּדְרָה',                        # the series, ha-sid-RA
    'השוו': '{haʃ.ˈvu|השוו}',                  # compare! hash-VU (approved; Android d626b07 had hish-VO)
    'לריבוע': '{la.ʁi.ˈbu.a|לריבוע}',          # into the (middle) square: la-ri-BU-a (Android 4c7c1b2 / b3349dc)
    # The catch games (Android CatchSpeech.hebrewVoice, the owner's rounds 2-5).
    'ומצאו': '{u.mits.ˈʔu|ומצאו}',             # approved (rules.md 1)
    'בכתב': '{biχ.ˈtav|בכתב}', 'ובכתב': '{u.viχ.ˈtav|ובכתב}',  # in cursive: bich-TAV (IPA: a pointed בִּ at the start
                                               # of a word gets an extra "e", rules.md 6b)
    'בדפוס': '{bi.ˈdfus|בדפוס}',               # in print: bi-DFUS, not be-dfus (the owner on Android)
    'מלבן': 'מַלְבֵּן', 'המלבן': 'הַמַּלְבֵּן',     # mal-BEN (Android)
    'אליפסה': '{ʔe.ˈlip.sa|אליפסה}', 'האליפסה': '{ha.ʔe.ˈlip.sa|האליפסה}',  # e-LIP-sa (the owner)
    'מעוין': '{me.ʔu.ˈjan|מעוין}', 'המעוין': '{ha.me.ʔu.ˈjan|המעוין}',      # me-u-YAN (Android מְעֻיָּן)
    'מחומש': '{me.χu.ˈmaʃ|מחומש}', 'המחומש': '{ha.me.χu.ˈmaʃ|המחומש}',      # me-chu-MASH (Android מְחֻמָּשׁ)
    'משושה': '{me.ʃu.ˈʃe|משושה}', 'המשושה': '{ha.me.ʃu.ˈʃe|המשושה}',        # me-shu-SHE (Android מְשֻׁשֶּׁה)
    'טרפז': '{tʁa.ˈpez|טרפז}', 'הטרפז': '{ha.tʁa.ˈpez|הטרפז}',              # tra-PEZ (not heard by the owner yet)
    # Numbers, the feminine counting form (as the Toy Store's): E-ser, shmo-NE, the teens one word with one stress.
    **{word: said for word, said in TOY_STORE_SAID.items() if 'עשר' in word or word == 'שמונה'},
    'ושמונה': '{u.ʃmo.ˈne|ושמונה}',            # 28, 38 ...: u- before a shva (rules.md 8), shmo-NE (feminine)
}
# A catch-game sentence starts with מצאו: in a short phrase the ʔ of the approved {mits.ˈʔu} gives an echo on the א,
# so there it is {mits.ˈu|מצאו} (rules.md 1). Also after a sentence break ("…ובכתב. מצאו אותה בכתב!").
PLUS_CATCH_FIND_START = re.compile(r'(^|[.!?]\s+)מצאו(?=\s)')
PLUS_CATCH_TENS = ['', '', 'עשרים', 'שלושים', 'ארבעים', 'חמישים', 'שישים', 'שבעים', 'שמונים', 'תשעים']
# CatchRules.hebrewAll: every letter, each final right after its letter; a final is said "כ' סופית" (spokenLetter).
PLUS_CATCH_LETTERS = 'אבגדהוזחטיכלמנסעפצקרשת'
PLUS_CATCH_FINALS = {'כ': 'ך', 'מ': 'ם', 'נ': 'ן', 'פ': 'ף', 'צ': 'ץ'}
PLUS_CATCH_SHAPES = ['Circle', 'Square', 'Triangle', 'Star', 'Heart', 'Rectangle', 'Oval', 'Rhombus', 'Pentagon',
                     'Hexagon', 'Trapezoid']
# CatchGameCopy.spokenInstructions: the instructions said aloud (the others are only shown).
PLUS_CATCH_INSTRUCTIONS = {
    'catchGame.meetCursive': 'This is the letter in print and in cursive. Catch it in cursive!',
    'catchGame.meetLower': 'Here are the big letter and the small letter. Catch the small one!',
    'catchGame.findCursive': 'Catch the matching letter in cursive!', 'catchGame.findPrint': 'Catch the matching letter in print!',
    'catchGame.findLower': 'Catch the matching lowercase letter!', 'catchGame.findUpper': 'Catch the matching uppercase letter!',
    'catchGame.countNumber': 'Count and catch the correct number!',
}
PLUS_CATCH_MAX_LEVEL = 5  # CatchRules.maxLevel: "you finished level N" for 1-4, then "all the levels"
SEQUENCE_BRIDGE_INSTRUCTIONS = {  # Sources/SequenceBridge (SequenceBridgeSpeechTexts.instructionKeys)
    'sequenceBridge.numbers.instructionOne': 'Which number is missing? Drag it to its place on the bridge',
    'sequenceBridge.numbers.instructionMany': 'Which numbers are missing? Drag them to their places on the bridge',
    'sequenceBridge.shapes.instructionOne': 'Which shape is missing? Drag it to complete the pattern on the bridge',
    'sequenceBridge.shapes.instructionMany': 'Which shapes are missing? Drag them to complete the pattern on the bridge',
}
# Big · Small · Equal says one text per stage: the stage's sentence, a space, then bigSmallEqual.drag
# (BigSmallEqualCopy.instruction, BigSmallEqualSpeech.allHebrewSpokenTexts).
BIG_SMALL_EQUAL_STAGES = {'bigSmallEqual.level1': 'Compare the amounts.', 'bigSmallEqual.level2': 'Now compare the numbers.',
                          'bigSmallEqual.level3': 'Now bigger numbers.', 'bigSmallEqual.mixed': 'Now everything together!'}
# The Number Bridge says its numbers in the learned language: a brick tapped or placed, and the hint's counting
# ("4, 5, 6" finds the clip of each number). The same texts as Math Plus's numbers (said from the digits).
PLUS_CATCH_NUMBERS = range(0, 101)


def plus_catch_said(text):
    return respell(text, PLUS_CATCH_SAID)


def plus_catch_texts(hebrew):
    """[(text, record, english, source)]: every whole sentence the plus-catch games say, as recorded."""
    out = []
    for catalog_key, english in SEQUENCE_BRIDGE_INSTRUCTIONS.items():
        text = hebrew(catalog_key)
        out.append((text, plus_catch_said(text), english, 'sequence bridge'))
    for catalog_key, english in BIG_SMALL_EQUAL_STAGES.items():
        text = hebrew(catalog_key) + ' ' + hebrew('bigSmallEqual.drag')
        out.append((text, plus_catch_said(text), english + ' Drag the right sign into the middle square.',
                    'big small equal'))
    for number in PLUS_CATCH_NUMBERS:
        out.append((str(number), str(number), str(number), 'number'))
    out += catch_game_texts(hebrew)
    return out


def catch_counting(n):
    """ToyStoreHebrewNumbers.counting, 1 to 99 (the catch games say their numbers as Hebrew words)."""
    if 1 <= n <= 19:
        return TOY_STORE_FEMININE[n]
    return PLUS_CATCH_TENS[n // 10] + ('' if n % 10 == 0 else ' ו' + TOY_STORE_FEMININE[n % 10])


def catch_said(text):
    return plus_catch_said(PLUS_CATCH_FIND_START.sub(lambda m: m.group(1) + '{mits.ˈu|מצאו}', text))


def catch_game_texts(hebrew):
    """[(text, record, english, source)]: CatchGameCopy.allHebrewSpokenTexts (Sources/CatchGame), as recorded."""
    out = []

    def fill(catalog_key, value):
        return hebrew(catalog_key).replace('%1$@', value)

    def letter_said(letter, final=None):  # a letter inside a sentence is said by its approved name (LETTER_NAMES)
        return LETTER_NAMES[letter] + (' סוֹפִית' if final else '')

    for letter in PLUS_CATCH_LETTERS:
        for final in ([None, PLUS_CATCH_FINALS[letter]] if letter in PLUS_CATCH_FINALS else [None]):
            shown = letter + "' סופית" if final else letter  # CatchRules.spokenLetter
            name = f'the letter {"final " if final else ""}{letter}'
            for key, english in (('catchGame.sayFindLetter', 'Find'), ('catchGame.sayFindCursive', 'Find in cursive')):
                text = hebrew(key) + ' ' + shown
                record = catch_said(hebrew(key)) + ' ' + letter_said(letter, final)
                out.append((text, record, f'{english} {name}', 'catch letters'))
    for key, english in (('catchGame.sayFindLetter', 'Find the letter (then an English letter)'),
                         ('catchGame.sayFindLower', 'Find the small letter (then an English letter)')):
        out.append((hebrew(key), catch_said(hebrew(key)), english, 'catch letters'))
    for key, english in PLUS_CATCH_INSTRUCTIONS.items():
        out.append((hebrew(key), catch_said(hebrew(key)), english, 'catch letters'))
    for n in range(1, 100):
        word = catch_counting(n)
        text = fill('catchGame.sayFindNumber %@', word)
        out.append((text, catch_said(text), f'Find the number {n}', 'catch numbers'))
        out.append((word, catch_said(word), str(n), 'catch numbers'))
    for shape in PLUS_CATCH_SHAPES:
        for key, english in ((f'catchGame.sayShape{shape}', f'Find the {shape.lower()}!'),
                             (f'catchGame.shape{shape}', shape)):
            out.append((hebrew(key), catch_said(hebrew(key)), english, 'catch shapes'))
    for key, english in (('catchGame.tryAgain', 'Try again!'), ('catchGame.tryAlmost', 'Almost! Try once more.'),
                         ('catchGame.allDone', 'Amazing! You finished all the levels!'),
                         ('catchGame.welcomeBack', 'Welcome back!')):
        out.append((hebrew(key), catch_said(hebrew(key)), english, 'catch games'))
    for level in range(1, PLUS_CATCH_MAX_LEVEL):
        text = fill('catchGame.levelDone %@', catch_counting(level))
        out.append((text, catch_said(text), f'Well done! You finished level {level}!', 'catch games'))
    return out


# ---- Minik's Cinema (Sources/Cinema): every Hebrew text it says --------------------------------------------------------
# The films are data (Resources/Cinema/films/<id>/film.json, Android assets/cinema, 93e089f). CinemaGame says a narration
# part that goes on after a comma in one breath with the part before (CinemaNarrationTimeline.group, Android d0821e4), so
# that group is one recording: the comma keeps its own pause (the owner's decision on Android, 2026-12-16) and
# CinemaVoiceTiming finds where each part starts in the clip. Every other part, each question, feedback and closing
# message is recorded whole (CinemaVoice plays a clip only when one clip is the whole text). The films' names and the
# answers' names are never said. The instructions are said in the interface language. CinemaSpeechTests checks that
# each text finds its one clip.
CINEMA_FILMS = REPO / 'Resources' / 'Cinema' / 'films'
# The owner's word decisions for the films on Android (CinemaSpeech, CatchSpeech.hebrewVoice and the films' "voice"
# spellings, rounds 2026-12-12 to 2026-12-16), written the way Hila is told (rules.md). Trying: not heard on Hila yet.
CINEMA_SAID = {
    # The name inside a sentence, tagged with its verb as the approved {ˈmi.nɪk ʔo.ˈtseʁ|מיניק עוצר}; הרגיש is
    # hir-GISH (he felt), not ha-ra-GISH (Android round 3); רצה is ra-TSA (he wanted), not RA-tsa (she ran).
    'מיניק הרגיש': '{ˈmi.nɪk hiʁ.ˈgiʃ|מיניק הרגיש}',
    'הרגיש': '{hiʁ.ˈgiʃ|הרגיש}',
    'מיניק רצה': '{ˈmi.nɪk ʁa.ˈtsa|מיניק רצה}',
    # The owner (Hila page, 2026-12-19) rejected the name at the start of these sentences, plain and with the two-word
    # tag ("מיניק הרגיש עצוב."): a short break after it, cut out again (⏸50→40), as the approved "עזרו למיניק ⏸ להכין".
    'מיניק היה': '{ˈmi.nɪk|מיניק} ⏸50→40 היה', 'מיניק הציע': '{ˈmi.nɪk|מיניק} ⏸50→40 הציע',
    'מיניק הרגיש עצוב': '{ˈmi.nɪk|מיניק} ⏸50→40 {hiʁ.ˈgiʃ|הרגיש} עצוב', 'מיניק התעורר': '{ˈmi.nɪk|מיניק} ⏸50→40 התעורר',
    'מיניק יצא': '{ˈmi.nɪk|מיניק} ⏸50→40 יצא', 'מיניק התרגש': '{ˈmi.nɪk|מיניק} ⏸50→40 התרגש',
    'מיניק נרגע': '{ˈmi.nɪk|מיניק} ⏸50→40 נרגע',
    # Tags that start with an unstressed syllable keep MI-nik inside a sentence, as {le.ˈmi.nɪk|למיניק}.
    'ומיניק': '{u.ˈmi.nɪk|ומיניק}',             # u-MI-nik (Android וּמִינִק)
    'כשמיניק': '{ke.ʃe.ˈmi.nɪk|כשמיניק}',       # ke-she-MI-nik (Android כְּשֶׁמִינִק)
    'במתנה': '{be.ma.ta.ˈna|במתנה}',             # be-ma-ta-NA, as a gift (Android בְּמַתָּנָא)
    # ba-CHE-der, in the room (a segolate stays מלעיל). Android added a comma before עם for Google's voice; Hila gets
    # no comma (no pause the text has not). The doubled vowel (the לסל trick) gave an extra syllable here: the owner
    # heard "בה-החדר" and לתיק as "להעתיק" (2026-12-19), so one plain a (recognizer: b-ə-CHE-der, l-a-TIK).
    'בחדר': '{ba.ˈχe.deʁ|בחדר}',
    'לתיק': '{la.ˈtik|לתיק}',                    # la-TIK, into the bag
    'ובקבוק': '{u.vak.ˈbuk|ובקבוק}',             # u-vak-BUK (Android וּבָקְבּוּק)
    'בהפסקה': '{ba.haf.sa.ˈka|בהפסקה}',          # ba-haf-sa-KA, at the recess (Android בַּהַפְסָקָה)
    'בכדור': '{ba.ka.ˈduʁ|בכדור}',               # ba-ka-DUR (the Magic Lab's approved form; כדור as {ka.ˈduʁ|כדור})
    # The friend "was happy": the verb sa-MACH (Android שָׂמַח); "היה שמח" stays the adjective sa-ME-ach.
    # והחבר is ve-a-cha-VER, not ve-he-cha-VER (owner 2026-12-19). {ve.(h)a.χa.ˈveʁ} and וְהַחָבֵר lost the middle
    # syllable (ve-cha-ver); only the pharyngeal ħ kept an "a" there (recognizer), so it is that (trying).
    'והחבר שמח': '{ve.ha.ħa.ˈveʁ|והחבר} {sa.ˈmaχ|שמח}',
    'הילד שמח': 'הילד {sa.ˈmaχ|שמח}',
    'שם לב': '{sam.ˈlev|שם לב}',                 # sam LEV, noticed (Android שָׂם לֵב), not sham (there) or shem (name)
    # The eraser, MA-chak (a segolate), not mi-CHEK (he erased): Android's spelling.
    'המחק': 'הַמַּחַק', 'מחק': 'מַחַק',
    # The (woman) teacher, ha-mo-RA (the owner, 2026-12-16), and she helped, az-RA (עָזְרָה, not the noun ez-RA).
    # Feminine ־ָה words take IPA (rules.md 3: vowel points failed for דומה).
    'המורה': '{ha.mo.ˈʁa|המורה}', 'שהמורה עזרה': '{ʃe.ha.mo.ˈʁa|שהמורה} {ʔaz.ˈʁa|עזרה}',
    'מהמורה': '{me.ha.mo.ˈʁa|מהמורה}',
    # שלו said lightly, joined to הראשון, so it is not heard as שלא (the owner, Android round 4): one stress.
    'הראשון שלו': '{ha.ʁi.ˈʃon.ʃe.lo|הראשון שלו}',
    # The ordering instruction: Sad-RU (approved on the website, page 3) and ba-si-PUR, in the story (Android
    # בַּסִּפּוּר; IPA, as a pointed dagesh letter at a word's start gets an extra e, rules.md 6b).
    'סדרו': '{sad.ˈʁu|סדרו}',
    'בסיפור': '{ba.si.ˈpuʁ|בסיפור}',
}
# The instructions said by the speaker button and when their screen appears (CinemaGame.speakInstruction).
CINEMA_INSTRUCTIONS = {'cinema.chooseFilm': 'Choose a film', 'cinema.putInOrder': 'Put the pictures in the correct order.'}


def cinema_said(text):
    return respell(text, CINEMA_SAID)


def cinema_texts(hebrew):
    """[(text, record, english)]: every Hebrew text the cinema says, as recorded."""
    out = [(hebrew(k), cinema_said(hebrew(k)), english) for k, english in CINEMA_INSTRUCTIONS.items()]
    for path in sorted(CINEMA_FILMS.glob('*/film.json')):
        film = json.loads(path.read_text(encoding='utf-8'))
        name = film['id']
        parts = [(s['text']['he'], s['text']['en']) for s in film['narration']]
        first = 0
        while first < len(parts):  # CinemaNarrationTimeline.group: the parts after a comma join the one before
            end = first + 1
            while end < len(parts) and parts[end - 1][0].rstrip().endswith(','):
                end += 1
            text = ' '.join(p[0] for p in parts[first:end])
            out.append((text, cinema_said(text), f'{name}: ' + ' '.join(p[1] for p in parts[first:end])))
            first = end
        for question in film['questions']:
            for kind in ('question', 'feedback'):
                if question.get(kind):
                    text = question[kind]['he']
                    out.append((text, cinema_said(text), f'{name} {kind}: {question[kind]["en"]}'))
        if film.get('closing'):
            text = film['closing']['he']
            out.append((text, cinema_said(text), f'{name} closing: {film["closing"]["en"]}'))
    return out


def catalog_hebrew():
    strings = json.loads(CATALOG.read_text(encoding='utf-8'))['strings']

    def hebrew(catalog_key):
        unit = strings.get(catalog_key, {}).get('localizations', {}).get('he', {}).get('stringUnit', {})
        value = unit.get('value')
        if not value:
            sys.exit(f'No Hebrew for catalog key {catalog_key!r}')
        return value
    return hebrew


def read_table(name):
    """Two tab-separated columns; # starts a comment; \\n is a line break."""
    rows = {}
    path = HERE / name
    if path.exists():
        for line in path.read_text(encoding='utf-8').splitlines():
            if line.strip() and not line.lstrip().startswith('#'):
                written, spoken = line.replace('\\n', '\n').split('\t')
                rows[written.strip()] = spoken.strip()
    return rows


def respell(text, respellings):
    """Whole-word replacements, longest first; a word already replaced by "{ipa|word}" is left alone.
    Quote marks around a button name (״הוספה״) are dropped: Hila read them as part of the word."""
    text = re.sub(r'״(?=[֐-׿])|(?<=[֐-׿])״(?![֐-׿])', '', text)
    for written in sorted(respellings, key=len, reverse=True):
        pieces = re.split(r'(\{[^{}]*\})', text)
        text = ''.join(piece if piece.startswith('{') else
                       re.sub(r'(?<![\w֐-׿])' + re.escape(written) + r'(?![\w֐-׿])', respellings[written], piece)
                       for piece in pieces)
    return text


def collect():
    """key -> {'text': what the app says, 'record': what is recorded, 'sources': [...],
    'english': [what it means, for the review page]}."""
    hebrew = catalog_hebrew()
    respellings, overrides = read_table('respellings.tsv'), read_table('overrides.tsv')
    texts = {}

    def add(text, source, record=None, english=None):
        k = key(text)
        if not k:
            return
        entry = texts.setdefault(k, {'text': text, 'record': None, 'sources': [], 'english': []})
        if record and not entry['record']:
            entry['record'] = record
        if source not in entry['sources']:
            entry['sources'].append(source)
        if english and english not in entry['english']:
            entry['english'].append(english)

    for element in ET.parse(VOCABULARY).getroot().iter('word'):
        word = element.get('he')
        if word:
            add(word, 'word', english=element.get('en'))
        legacy = LEGACY_SPEECH.get(element.get('key'))
        if legacy:
            add(legacy, 'word', record=word, english=element.get('en'))

    alphabet = ALPHABET.read_text(encoding='utf-8')
    hebrew_alphabet = alphabet[alphabet.index('static let hebrewAlphabet'):]
    hebrew_alphabet = hebrew_alphabet[:hebrew_alphabet.index('\n    ]')]
    for line in re.findall(r'AlphabetItem\(key:[^\n]*', hebrew_alphabet):
        letter, word = re.search(r'letter: "([^"]+)", word: "([^"]+)"', line).groups()
        spoken = re.search(r'spokenLetter: "([^"]+)"', line)
        spoken = spoken and spoken.group(1)
        letter_key = re.search(r'key: "([^"]+)"', line).group(1)
        add(word, 'alphabet word', english=f'the picture word for {letter_key}')
        if letter in FINAL_LETTERS:
            name = LETTER_NAMES[FINAL_LETTERS[letter]] + ' סוֹפִית'
            add(spoken or letter, 'letter', record=name, english=f'the letter {letter_key}')
            add(letter, 'letter', record=name, english=f'the letter {letter_key}')
        else:
            add(letter, 'letter', record=LETTER_NAMES[letter], english=f'the letter {letter_key}')

    for source, keys in PHRASE_KEYS.items():
        for catalog_key in keys:
            add(hebrew(catalog_key), source, english=catalog_key)
    add('\n'.join(hebrew(k) for k in SOCCER_INTRODUCTION), 'soccer introduction',
        english=' '.join(SOCCER_INTRODUCTION))
    for source, text in FIXED_HEBREW.items():
        add(text, source, english=FIXED_ENGLISH[source])
    for word, (record, english) in PICTURE_GAME_WORDS.items():
        add(word, 'picture games', record=record, english=english)
    for run in STREAK_RUNS:
        add(f'{run} {hebrew("correct answers in a row")}', 'streak', english=f'{run} correct answers in a row')
    for text, record, english in toy_store_texts(hebrew):
        add(text, 'toy store', record=record, english=english)
    parts = read_table(TOY_STORE_PARTS_FILE)
    for part_key, english in toy_store_part_keys().items():
        if part_key in parts:
            add(part_key, 'toy store part', record=parts[part_key], english=english)
    for part_key, (record, english) in syllables_part_keys().items():
        add(part_key, 'syllables part', record=record, english=english)
    for text, record, english, source in plus_catch_texts(hebrew):  # the catch games, Big · Small · Equal, the bridges
        # A text the app already says elsewhere (a word: מחומש, שמונה, עשר) keeps its recording.
        add(text, source, record=None if key(text) in texts else record, english=english)
    # The Magic Lab (magic_lab.py): its sounds, words, sentences and host lines. A text whose clip is already there (a
    # vocabulary word, an approved line) keeps its recording; only new texts are recorded as the lab says them.
    sys.path.insert(0, str(HERE))
    import magic_lab
    strings = json.loads(CATALOG.read_text(encoding='utf-8'))['strings']
    for text, record, english, source in magic_lab.magic_lab_texts(hebrew, magic_lab.catalog_english(strings)):
        add(text, source, record=None if key(text) in texts else record, english=english)
    for text, record, english in cinema_texts(hebrew):
        add(text, 'cinema', record=record, english=english)

    for entry in texts.values():
        record = entry['record'] or entry['text']
        entry['record'] = overrides.get(entry['text'], respell(record, respellings))
    return texts


def write_texts(texts):
    lines = ['key\trecorded text\tsaid for']
    for k, entry in sorted(texts.items()):
        lines.append('\t'.join([k, entry['record'].replace('\n', ' / '), ', '.join(entry['sources'])]))
    (HERE / APP['texts']).write_text('\n'.join(lines) + '\n', encoding='utf-8')


# Minik Math Plus: every catalog text (instructions, how-to cards, rule cards, praise, the
# words for + − × ÷ < = >), split at its number placeholders, and the numbers its exercises
# are read with. MathReadAloud reads "3 + □ = 7" as "3 ועוד כמה שווה 7"; the app puts that
# together from these clips.
MATH_NUMBERS = range(0, 1001)
PLACEHOLDER = re.compile(r'%(?:\d+\$)?(?:lld|ld|lu|llu|d|i|u|@|(?:\.\d+)?f)')


def collect_mathplus():
    strings = json.loads(CATALOG.read_text(encoding='utf-8'))['strings']
    respellings, overrides = read_table('respellings.tsv'), read_table('overrides.tsv')
    texts = {}

    def add(text, source, english=None):
        k = key(text)
        if any(ch.isalnum() for ch in k):  # not a lone symbol left between placeholders
            entry = texts.setdefault(k, {'text': text.strip(), 'record': None, 'sources': [], 'english': []})
            if source not in entry['sources']:
                entry['sources'].append(source)
            if english and english not in entry['english']:
                entry['english'].append(english)

    def units(localization):
        if 'stringUnit' in localization:
            yield localization['stringUnit'].get('value') or ''
        for variants in localization.get('variations', {}).values():
            for variant in variants.values():
                yield from units(variant)

    for catalog_key, entry in strings.items():
        for value in units(entry.get('localizations', {}).get('he', {})):
            for piece in PLACEHOLDER.split(value):
                add(piece, 'catalog', english=catalog_key if piece.strip() == value.strip() else f'part of: {catalog_key}')
    for number in MATH_NUMBERS:
        add(str(number), 'number', english=str(number))
        add(f'{number:,}', 'number', english=str(number))  # 1,000 as the Hebrew locale writes it
    # A text Minik Plus also says is recorded as Minik Plus records it, with its game's own spellings (TOY_STORE_SAID,
    # PLUS_CATCH_SAID, CINEMA_SAID, magic_lab.py). With only respellings.tsv, Math Plus said "גשר האותיות של מיניק" and
    # "השמיעו" unfixed (owner's Math Plus page, 2026-12-19).
    plus = collect()
    for k, entry in texts.items():
        same = k in plus and plus[k]['text'] == entry['text']  # the same key can be another text ("מספרים" / scissors)
        entry['record'] = overrides.get(entry['text'], plus[k]['record'] if same else respell(entry['text'], respellings))
    return texts


# ---- Recording ----------------------------------------------------------------------------------------------------------

# "{kaˈtsav|קצב}" in a recorded text is said exactly as the IPA before the bar (Hila follows
# it, stress included), for words that vowel marks don't fix.
PHONEME = re.compile(r'\{([^{}|]+)\|([^{}]+)\}')
# "יהיה ⏸200 {fa|FA}": a pause of exactly 200 ms between two words, where Hila runs them together
# (owner, 2026-11-04: "הצליליהיפה"). A comma gives about 500 ms.
PAUSE = re.compile(r'\s*⏸(\d+)\s*')
# "{le.ˈmi.nɪk|למיניק} ⏸50→40 להכין": recorded with that short break (the word before it then ends as before a pause,
# with its own stress: le-MI-nik, not le-mi-NIK), then the quiet it leaves is cut to 40 ms, so no pause is heard
# (owner 2026-12-16, Toy Store). One per text; Minik Plus clips (synthesize_tail).
PAUSE_CUT = re.compile(r'⏸(\d+)→(\d+)')
QUIET_DB = -32  # 10 ms stretches this far under the clip's loudest are quiet (it takes the end of a k release too)
# The quiet to cut is the break's own. "נכון! {ˈmi.nɪk|מיניק} ⏸50→40 היה…" has a longer quiet after "נכון!", and
# cutting the longest one (before 2026-12-20) left the whole break after the name (owner: "pauses afterwards",
# "returns to the big pause"). Each . ! ? , : ; before the break makes a quiet of its own first.
PAUSE_BEFORE = re.compile(r'[.!?,:;](?=\s)')


def break_index(text):
    """Which quiet stretch (0 = the first) the ⏸N→M break leaves, counting the punctuation before it."""
    cut = PAUSE_CUT.search(text)
    return len(PAUSE_BEFORE.findall(text[:cut.start()])) if cut else None


def shorten_quiet(samples, rate, keep_ms, which=None):
    """samples with one quiet stretch inside the speech cut down to keep_ms (a 5 ms crossfade): the which-th stretch of
    120 ms or more, in time order, or the longest when which is None or there are fewer."""
    import math
    step = rate // 100
    levels = [math.sqrt(sum(s * s for s in samples[i:i + step]) / step) for i in range(0, len(samples) - step, step)]
    peak = max(levels) or 1
    quiet = [20 * math.log10(level / peak + 1e-9) <= QUIET_DB for level in levels]
    loud = [i for i, q in enumerate(quiet) if not q]
    best, start, stretches = (0, 0, 0), None, []
    for i in range(loud[0], loud[-1] + 1):
        if quiet[i] and start is None:
            start = i
        if not quiet[i] and start is not None:
            best = max(best, (i - start, start, i))
            if i - start >= 12:
                stretches.append((i - start, start, i))
            start = None
    if which is not None and which < len(stretches):
        best = stretches[which]
    _, first, last = best
    cut_from, cut_to = (first * 10 + keep_ms // 2) * rate // 1000, (last * 10 - keep_ms // 2) * rate // 1000
    out, rest, fade = samples[:cut_from], samples[cut_to:], int(0.005 * rate)
    for i in range(fade):
        weight = i / fade
        out[len(out) - fade + i] = int(out[len(out) - fade + i] * (1 - weight) + rest[i] * weight)
    out.extend(rest[fade:])
    return out


def synthesize(text, voice, region, secret, output_format='audio-24khz-48kbitrate-mono-mp3'):
    lines = [html.escape(line.strip()) for line in text.split('\n') if line.strip()]
    body = PHONEME.sub(r"<phoneme alphabet='ipa' ph='\1'>\2</phoneme>", '<break time="500ms"/>'.join(lines))
    body = PAUSE.sub(r' <break time="\1ms"/> ', body)
    ssml = (f"<speak version='1.0' xml:lang='he-IL'><voice name='{voice}'>{body}</voice></speak>").encode('utf-8')
    request = urllib.request.Request(
        f'https://{region}.tts.speech.microsoft.com/cognitiveservices/v1', data=ssml, method='POST',
        headers={
            'Ocp-Apim-Subscription-Key': secret,
            'Content-Type': 'application/ssml+xml',
            'X-Microsoft-OutputFormat': output_format,
            'User-Agent': 'minik-hebrew-speech',
        })
    for attempt in range(8):
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code in (429, 500, 502, 503, 504) and attempt < 7:
                wait = int(error.headers.get('Retry-After') or 0) or 15 * (attempt + 1)
                print(f'  Azure answered {error.code}; waiting {wait} s')
                time.sleep(wait)
                continue
            sys.exit(f'Azure answered {error.code}: {error.read()[:300]!r}')
        except (urllib.error.URLError, TimeoutError, ConnectionError, http.client.HTTPException) as error:
            if attempt < 7:
                print(f'  {error!r}; trying again')
                time.sleep(10)
                continue
            sys.exit(f'Could not reach Azure: {error}')


def user_variable(name):
    """The environment variable, or on Windows the user variable set after this terminal opened."""
    if os.environ.get(name):
        return os.environ[name]
    try:
        import winreg
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, 'Environment') as variables:
            return winreg.QueryValueEx(variables, name)[0]
    except (ImportError, OSError):
        return None


# MP3 bit rate. 48 until 2026-12-20: the owner heard a "metallic, squeaky echo" (כל הכבוד at the start of a sentence,
# מקום, הכול, כדי, קודם, a held קוֹ). Measured: at 48 kbps LAME switches whole bands above 4 kHz on and off (holes and
# streaks in the spectrogram), its noise only 2-8 dB under the voice there, and before a k after a pause it smears
# noise into the silence (pre-echo). At 128 kbps the noise is 15-22 dB under the voice and the pre-echo is gone.
# `reencode` rebuilds the clips already in the app at this rate, from the same Azure takes.
BIT_RATE = 128

# Azure returns at least 1.8 s, so a short word ends in a second of silence, and the app waits
# for a clip to end before it says the next thing. The tail is cut at whole MP3 frames (this
# format's frames are all 72 * bit rate / 24 kHz bytes: 144 at 48 kbps, 384 at 128 kbps; 24 ms), so nothing is re-encoded.
FRAME_BYTES, FRAME_SECONDS, TAIL_SECONDS = 72 * BIT_RATE * 1000 // 24000, 0.024, 0.15


def trim(data):
    """The clip without its silent tail (needs miniaudio; see the record command)."""
    import miniaudio
    decoded = miniaudio.decode(data, output_format=miniaudio.SampleFormat.SIGNED16, nchannels=1, sample_rate=24000)
    loud = [i for i, sample in enumerate(decoded.samples) if abs(sample) > 500]
    if not loud or len(data) % FRAME_BYTES:
        return data
    end = loud[-1] / 24000 + TAIL_SECONDS
    frames = int(end / FRAME_SECONDS) + 3
    return data[:min(len(data), frames * FRAME_BYTES)]


# Math Plus: 30 ms before the voice starts and 80 ms after it ends, encoded like Azure's MP3s.
LEAD_SECONDS, CLOSE_TAIL_SECONDS = 0.03, 0.08


def synthesize_close(text, voice, region, secret):
    """An MP3 cut close at both ends: Azure's PCM, trimmed, then encoded (needs lameenc). "⏸50→40" is recorded
    with the break and its quiet cut to 40 ms, as in synthesize_tail (before 2026-12-19 Math Plus sent "→40" to Azure)."""
    import array
    import io
    import wave
    cut = PAUSE_CUT.search(text)
    # ⏸\1 keeps the break's length. Before 2026-12-20 this line sent "⏸" and a control character to Azure: no
    # break, and Hila read the sign as a sound (owner: "להשלים sounds like כשלהשלים").
    with wave.open(io.BytesIO(synthesize(PAUSE_CUT.sub(r'⏸\1', text), voice, region, secret,
                                         'riff-24khz-16bit-mono-pcm'))) as audio:
        rate = audio.getframerate()
        samples = array.array('h', audio.readframes(audio.getnframes()))
    if cut:
        samples = shorten_quiet(samples, rate, int(cut.group(2)), break_index(text))
    loud = [i for i, sample in enumerate(samples) if abs(sample) > 500]
    if loud:
        start = max(0, loud[0] - int(LEAD_SECONDS * rate))
        samples = samples[start:loud[-1] + int(CLOSE_TAIL_SECONDS * rate)]
    return encode(samples, rate)


# "✂468-905✂{biχ.ˈʁu|בחרו} משחק …": the text is recorded whole and only 468 ms to 905 ms of it is
# kept, for a word Hila says right only inside a sentence (Azure records a text the same way
# every time, so the times stay right). It gets LEAD_SECONDS of quiet before and
# CLOSE_TAIL_SECONDS after; "✂468-905/0,10✂" gives 0 ms before and 10 ms after instead.
# "✂…/0,0/wav✂" keeps the piece as 16-bit PCM (a .wav clip): an MP3 starts and ends with the
# encoder's own quiet (tens of ms), which would open a gap where the app plays two parts of one
# sentence back to back (the Toy Store's order list).
# "✂0-1790+1890-4421/0,0✂נכון! {ve.ˈmi.nɪk|ומיניק} היה…": two stretches put end to end (5 ms fades), to take a sound out
# of the middle: here the "ve" of a name recorded as ve-MI-nik, so Hila stresses MI (an unstressed syllable before the
# name, as in the approved למיניק) and no break is needed (owner 2026-12-20: the break made "a big pause").
CUT = re.compile(r'^✂(?P<a>\d+)-(?P<b>\d+)(?:\+(?P<c>\d+)-(?P<d>\d+))?(?:/(?P<lead>\d+),(?P<tail>\d+))?(?P<wav>/wav)?✂')
_CUT_SENTENCES = {}  # the whole recordings of this run: several parts are cut out of one sentence


def is_wav(record):
    cut = CUT.match(record)
    return bool(cut and cut.group('wav'))


def clip_file(text_key, record):
    """The clip's file name: clip_name, or .wav for a part kept as PCM."""
    name = clip_name(text_key)
    return name[:-4] + '.wav' if is_wav(record) else name


def cut_is_recorded(text, voice):
    """True when the whole sentence of a cut was already recorded in this run (no Azure request)."""
    return (text[CUT.match(text).end():], voice) in _CUT_SENTENCES


def synthesize_cut(text, voice, region, secret):
    import array
    import io
    import wave
    cut = CUT.match(text)
    sentence = text[cut.end():]
    if (sentence, voice) not in _CUT_SENTENCES:
        with wave.open(io.BytesIO(synthesize(sentence, voice, region, secret, 'riff-24khz-16bit-mono-pcm'))) as audio:
            _CUT_SENTENCES[(sentence, voice)] = (audio.getframerate(), array.array('h', audio.readframes(audio.getnframes())))
    rate, samples = _CUT_SENTENCES[(sentence, voice)]

    def stretch(start, end):
        part = samples[int(start) * rate // 1000:int(end) * rate // 1000]
        fade = min(int(0.005 * rate), len(part) // 2)
        for i in range(fade):
            part[i] = int(part[i] * i / fade)
            part[-1 - i] = int(part[-1 - i] * i / fade)
        return part

    piece = stretch(cut.group('a'), cut.group('b'))
    if cut.group('c'):
        piece += stretch(cut.group('c'), cut.group('d'))
    quiet = array.array('h', [0])
    lead = int(cut.group('lead')) / 1000 if cut.group('lead') else LEAD_SECONDS
    tail = int(cut.group('tail')) / 1000 if cut.group('tail') else CLOSE_TAIL_SECONDS
    samples = quiet * int(lead * rate) + piece + quiet * int(tail * rate)
    if cut.group('wav'):
        out = io.BytesIO()
        with wave.open(out, 'wb') as audio:
            audio.setnchannels(1)
            audio.setsampwidth(2)
            audio.setframerate(rate)
            audio.writeframes(samples.tobytes())
        return out.getvalue()
    return encode(samples, rate)


def synthesize_tail(text, voice, region, secret):
    """A Minik Plus clip: Azure's PCM from its start to TAIL_SECONDS after the voice, encoded here (lameenc).
    It replaces trim(synthesize(...)), which decodes Azure's MP3 with miniaudio: Windows Application Control
    blocks miniaudio's DLL on this PC since 2026-12."""
    import array
    import io
    import wave
    cut = PAUSE_CUT.search(text)
    said = PAUSE_CUT.sub(r'⏸\1', text)
    with wave.open(io.BytesIO(synthesize(said, voice, region, secret, 'riff-24khz-16bit-mono-pcm'))) as audio:
        rate = audio.getframerate()
        samples = array.array('h', audio.readframes(audio.getnframes()))
    if cut:
        samples = shorten_quiet(samples, rate, int(cut.group(2)), break_index(text))
    loud = [i for i, sample in enumerate(samples) if abs(sample) > 500]
    if loud:
        samples = samples[:loud[-1] + int(TAIL_SECONDS * rate)]
    return encode(samples, rate)


# "…בסוף ‖{ha.ki.ˈʃu|הקישו} על בדיקת התשובה.": the text is recorded whole, and from the mark on it is
# replaced by the rest recorded as a sentence of its own, where Hila stresses a word the way she
# does at the start of a sentence. The two meet at the quietest moment near the mark (best a
# voiceless sound, such as the ף before the ה).
SPLIT = '‖'


def synthesize_split(text, voice, region, secret, pause=0.0):
    import array
    import io
    import wave

    def pcm(said):
        # "⏸50→40" works here too (the rest "{ve.ha.χa.ˈveʁ|והחבר} ⏸50→40 שמח מאוד.": only on its own, with that break,
        # does Hila keep the h of והחבר, 2026-12-20). Before, "→40" reached Azure as text.
        cut = PAUSE_CUT.search(said)
        with wave.open(io.BytesIO(synthesize(PAUSE_CUT.sub(r'⏸\1', said), voice, region, secret,
                                             'riff-24khz-16bit-mono-pcm'))) as audio:
            rate, samples = audio.getframerate(), array.array('h', audio.readframes(audio.getnframes()))
        if cut:
            samples = shorten_quiet(samples, rate, int(cut.group(2)), break_index(said))
        return rate, samples

    rate, whole = pcm(text.replace(SPLIT, ''))
    time.sleep(pause)
    _, rest = pcm(text.split(SPLIT, 1)[1])
    loud = [i for i, sample in enumerate(rest) if abs(sample) > 500]
    rest = rest[max(0, loud[0] - int(0.04 * rate)):loud[-1] + int(CLOSE_TAIL_SECONDS * rate)]
    loud_whole = [i for i, sample in enumerate(whole) if abs(sample) > 500]
    # Where the rest starts inside the whole: the place where the loudness (every 10 ms) of the
    # rest's first 0.6 s best matches the whole's.
    step = rate // 100

    def loudness(samples):
        return [sum(abs(sample) for sample in samples[i:i + step]) / step for i in range(0, len(samples) - step, step)]

    whole_env, rest_env = loudness(whole), loudness(rest)[:60]

    def match(at):
        part = whole_env[at:at + len(rest_env)]
        if len(part) < len(rest_env):
            return -1
        mean_a, mean_b = sum(part) / len(part), sum(rest_env) / len(rest_env)
        a, b = [x - mean_a for x in part], [x - mean_b for x in rest_env]
        return sum(x * y for x, y in zip(a, b)) / ((sum(x * x for x in a) * sum(y * y for y in b)) ** 0.5 or 1)

    end = loud_whole[-1] // step
    start = max(range(max(0, end - len(loudness(rest)) - 60), max(1, end - len(loudness(rest)) + 60)), key=match)
    guess, window = (start + 4) * step, int(0.03 * rate)  # the rest has 40 ms before its first loud sound
    quietest = min(range(max(0, guess - int(0.04 * rate)), guess + int(0.01 * rate), int(0.005 * rate)),
                   key=lambda at: sum(abs(sample) for sample in whole[at:at + window]))
    out = whole[max(0, loud_whole[0] - int(LEAD_SECONDS * rate)):quietest + window // 2]
    overlap = int(0.01 * rate)
    for i in range(overlap):  # the end of the whole text fades into the rest
        weight = i / overlap
        out[len(out) - overlap + i] = int(out[len(out) - overlap + i] * (1 - weight) + rest[i] * weight)
    out.extend(rest[overlap:])
    return encode(out, rate)


def encode(samples, rate):
    """MP3 at BIT_RATE, with the ring of Hila's k turned down first (kring.py; owner 2026-12-21: "metallic echo")."""
    import lameenc
    import kring
    samples = kring.quiet(samples, rate)
    encoder = lameenc.Encoder()
    encoder.set_bit_rate(BIT_RATE)
    encoder.set_in_sample_rate(rate)
    encoder.set_channels(1)
    encoder.set_quality(2)
    return bytes(encoder.encode(samples.tobytes()) + encoder.flush())


# "מִיס⁀חַק": the parts recorded apart and put end to end in one clip, for a word Hila
# otherwise says with a vowel between them. "⁀150⁀" cuts 150 ms off the end of the part
# before (Hila draws out a word's last sound), "⁀150,40⁀" also 40 ms off the start of the
# part after (its soft beginning); a part that starts with "70%" is played that loud (so the
# stress falls on the next part).
JOIN = re.compile(r'⁀(?:(\d+)(?:,(\d+))?⁀)?')
GAIN = re.compile(r'^(\d+)%')


def synthesize_joined(text, voice, region, secret, pause=0.0):
    import array
    import io
    import wave
    pieces = JOIN.split(text)
    parts = pieces[0::3]
    cuts, starts = [int(ms or 0) for ms in pieces[1::3]], [int(ms or 0) for ms in pieces[2::3]]
    out, rate = array.array('h'), 24000
    for index, part in enumerate(parts):
        gain = GAIN.match(part)
        part, gain = (part[gain.end():], int(gain.group(1)) / 100) if gain else (part, 1.0)
        with wave.open(io.BytesIO(synthesize(part, voice, region, secret, 'riff-24khz-16bit-mono-pcm'))) as audio:
            rate = audio.getframerate()
            samples = array.array('h', audio.readframes(audio.getnframes()))
        if index < len(parts) - 1:
            time.sleep(pause)
        loud = [i for i, sample in enumerate(samples) if abs(sample) > 500]
        lead = LEAD_SECONDS if index == 0 else 0.005
        tail = (CLOSE_TAIL_SECONDS if APP['close'] else TAIL_SECONDS) if index == len(parts) - 1 else 0.01
        piece = [int(sample * gain) for sample in samples[max(0, loud[0] - int(lead * rate)):loud[-1] + int(tail * rate)]]
        if index:
            del out[max(0, len(out) - int(cuts[index - 1] * rate / 1000)):]
            del piece[:int(starts[index - 1] * rate / 1000)]
        overlap = min(int(0.01 * rate), len(out), len(piece)) if index else 0
        for i in range(overlap):  # the end of one part fades into the start of the next
            weight = i / overlap
            at = len(out) - overlap + i
            out[at] = int(out[at] * (1 - weight) + piece[i] * weight)
        out.extend(piece[overlap:])
    return encode(out, rate)


def record(texts, voice, per_minute, dry_run=False):
    recorded = json.loads(RECORDED.read_text(encoding='utf-8')) if RECORDED.exists() else {}
    wanted = {clip_file(k, entry['record']): entry for k, entry in texts.items()}
    todo = [(name, entry) for name, entry in sorted(wanted.items())
            if recorded.get(name) != {'voice': voice, 'text': entry['record']} or not (CLIPS / name).exists()]
    stale = sorted(p for p in CLIPS.glob('he-*.*') if p.suffix in ('.mp3', '.wav') and p.name not in wanted)
    print(f'{len(wanted)} texts, {len(todo)} to record with {voice}, {len(stale)} clips to delete')
    # A clip the owner approved on a check page is never recorded again or deleted (approved.json): pin its recording
    # with an override instead (rules.md 0). Synthesis varies, so a new take of the same text can sound different.
    approved = approved_clips()
    hit = [name for name, entry in todo if name in approved] + [p.name for p in stale if p.name in approved]
    if hit:
        for name in hit:
            print(f'  APPROVED {name}: {approved[name]["text"][:60]!r} was approved as {approved[name]["record"][:80]!r}')
        sys.exit(f'{len(hit)} approved clips would change: pin each with an override (its approved recording) first.')
    if dry_run:
        # What a record run would do, without Azure: every clip it records (new, or recorded again because its
        # text or voice changed) and every clip it deletes. Owner-approved clips must never be in either list.
        for name, entry in todo:
            was = recorded.get(name, {}).get('text')
            state = 'new' if not (CLIPS / name).exists() else f'AGAIN (was {was!r})'
            print(f'  record {name} {state}: {entry["text"][:70]!r} as {entry["record"][:90]!r}')
        for path in stale:
            print(f'  DELETE {path.name}: {recorded.get(path.name, {}).get("text", "?")[:80]!r}')
        return
    secret = user_variable('AZURE_SPEECH_KEY')
    region = user_variable('AZURE_SPEECH_REGION')
    if not secret or not region:
        sys.exit("Set the user environment variables AZURE_SPEECH_KEY and AZURE_SPEECH_REGION first.")
    CLIPS.mkdir(parents=True, exist_ok=True)
    pause = 60.0 / per_minute
    for index, (name, entry) in enumerate(todo, 1):
        started = time.monotonic()
        asks = True
        if CUT.match(entry['record']):
            asks = not cut_is_recorded(entry['record'], voice)
            clip = synthesize_cut(entry['record'], voice, region, secret)
        elif SPLIT in entry['record']:
            clip = synthesize_split(entry['record'], voice, region, secret, pause)
        elif JOIN.search(entry['record']):
            clip = synthesize_joined(entry['record'], voice, region, secret, pause)
        elif APP['close']:
            clip = synthesize_close(entry['record'], voice, region, secret)
        else:
            clip = synthesize_tail(entry['record'], voice, region, secret)
        (CLIPS / name).write_bytes(clip)
        recorded[name] = {'voice': voice, 'text': entry['record']}
        RECORDED.write_text(json.dumps(recorded, ensure_ascii=False, indent=1, sort_keys=True), encoding='utf-8')
        if index % 20 == 0 or index == len(todo):
            print(f'  {index}/{len(todo)}')
        if asks:
            time.sleep(max(0.0, pause - (time.monotonic() - started)))
    for path in stale:
        path.unlink()
        recorded.pop(path.name, None)
    RECORDED.write_text(json.dumps(recorded, ensure_ascii=False, indent=1, sort_keys=True), encoding='utf-8')
    manifest = {'voice': voice_display_name(voice),
                'clips': {k: clip_file(k, texts[k]['record']) for k in sorted(texts)}}
    (CLIPS / 'manifest.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    size = sum(p.stat().st_size for p in CLIPS.glob('he-*.*'))
    print(f'Done: {len(wanted)} clips, {size / 1024 / 1024:.1f} MB in {CLIPS.relative_to(REPO)}')


def reencode(texts, voice, app_name, out, per_minute):
    """Every clip in the app again at BIT_RATE, from the same Azure take, into <out>/<app>/ (the app is not changed).
    The same recording gives the same take; each new clip is checked against the app's clip by waveform (correlation
    of the two, under 4 kHz, at least 0.95, and the same length within 60 ms) and kept only then; the rest are listed in
    <out>/<app>-report.json with the reason. Clips made by hand (records starting with ⧉) and PCM parts are skipped.
    Azure's answers are cached in <out>/cache (the two apps share many texts). Runs again from where it stopped."""
    import hashlib
    import miniaudio
    import numpy as np
    global synthesize
    cache = out / 'cache'
    cache.mkdir(parents=True, exist_ok=True)
    dst = out / app_name
    dst.mkdir(parents=True, exist_ok=True)
    report_file = out / f'{app_name}-report.json'
    report = json.loads(report_file.read_text(encoding='utf-8')) if report_file.exists() else {}
    real = synthesize

    def cached(text, voice_, region_, secret_, output_format='audio-24khz-48kbitrate-mono-mp3'):
        path = cache / (hashlib.sha1(f'{voice_}|{output_format}|{text}'.encode('utf-8')).hexdigest() + '.bin')
        if path.exists():
            return path.read_bytes()
        started = time.monotonic()
        data = real(text, voice_, region_, secret_, output_format)
        path.write_bytes(data)
        time.sleep(max(0.0, 60.0 / per_minute - (time.monotonic() - started)))
        return data
    synthesize = cached

    def pcm(mp3):
        d = miniaudio.decode(mp3, output_format=miniaudio.SampleFormat.FLOAT32, nchannels=1, sample_rate=24000)
        return np.frombuffer(d.samples, dtype=np.float32).astype(float)

    def same_take(a, b):
        n = 1 << int(np.ceil(np.log2(len(a) + len(b))))
        keep = np.fft.rfftfreq(n, 1 / 24000) <= 4000
        fa, fb = np.fft.rfft(a, n) * keep, np.fft.rfft(b, n) * keep
        c = np.fft.irfft(fa * np.conj(fb), n)
        norm = np.sqrt((np.abs(fa) ** 2).sum() * (np.abs(fb) ** 2).sum()) / n * 2
        return float(c.max() / norm) if norm else 0.0

    secret = user_variable('AZURE_SPEECH_KEY')
    region = user_variable('AZURE_SPEECH_REGION')
    if not secret or not region:
        sys.exit("Set the user environment variables AZURE_SPEECH_KEY and AZURE_SPEECH_REGION first.")
    recorded = json.loads(RECORDED.read_text(encoding='utf-8'))
    wanted = {clip_file(k, entry['record']): entry for k, entry in texts.items()}
    todo = [(name, entry) for name, entry in sorted(wanted.items())
            if name.endswith('.mp3') and not entry['record'].startswith('⧉') and name not in report
            and recorded.get(name) == {'voice': voice, 'text': entry['record']} and (CLIPS / name).exists()]
    print(f'{len(wanted)} clips, {len(todo)} to re-encode at {BIT_RATE} kbps into {dst}')
    for index, (name, entry) in enumerate(todo, 1):
        rec = entry['record']
        try:
            if CUT.match(rec):
                clip = synthesize_cut(rec, voice, region, secret)
            elif SPLIT in rec:
                clip = synthesize_split(rec, voice, region, secret, 0.0)
            elif JOIN.search(rec):
                clip = synthesize_joined(rec, voice, region, secret, 0.0)
            elif APP['close']:
                clip = synthesize_close(rec, voice, region, secret)
            else:
                clip = synthesize_tail(rec, voice, region, secret)
        except Exception as error:  # noqa: BLE001 - one bad text must not stop the run
            report[name] = {'ok': False, 'why': f'error: {error}', 'text': entry['text']}
            continue
        old, new = pcm((CLIPS / name).read_bytes()), pcm(clip)
        corr = same_take(old, new)
        diff_ms = (len(new) - len(old)) / 24
        ok = corr >= 0.95 and abs(diff_ms) <= 60
        report[name] = {'ok': ok, 'corr': round(corr, 3), 'len_ms': round(diff_ms), 'text': entry['text']}
        if ok:
            (dst / name).write_bytes(clip)
        if index % 20 == 0 or index == len(todo):
            report_file.write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding='utf-8')
            bad = sum(1 for r in report.values() if not r['ok'])
            print(f'  {index}/{len(todo)}, {bad} not the same take', flush=True)
    report_file.write_text(json.dumps(report, ensure_ascii=False, indent=1), encoding='utf-8')
    synthesize = real


def voice_display_name(voice):
    """he-IL-HilaNeural -> Hila"""
    return re.sub(r'Neural$', '', voice.split('-')[-1])


def review(texts):
    import base64
    out = HERE / 'review'
    out.mkdir(exist_ok=True)
    page_name = 'index.html' if APP is APPS['plus'] else 'mathplus.html'
    rows = []
    for k, entry in sorted(texts.items(), key=lambda item: (item[1]['sources'][0], item[0])):
        clip = CLIPS / clip_name(k)
        if clip.exists():
            src = 'data:audio/mpeg;base64,' + base64.b64encode(clip.read_bytes()).decode('ascii')
            audio = f'<audio controls preload="none" src="{src}"></audio>'
        else:
            audio = '<i>not recorded</i>'
        said = html.escape(entry['text']).replace('\n', '<br>')
        recorded = '' if key(entry['record']) == k else f'<div class="rec">recorded as: {html.escape(entry["record"])}</div>'
        english = html.escape(' / '.join(entry.get('english', [])))
        rows.append(f'<tr><td>{html.escape(", ".join(entry["sources"]))}</td><td class="en">{english}</td>'
                    f'<td dir="rtl">{said}{recorded}</td><td>{audio}</td></tr>')
    page = f"""<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Minik Hebrew clips</title>
<style>body{{font:16px system-ui;margin:16px}}td{{padding:4px 8px;border-bottom:1px solid #ccc;vertical-align:middle}}
.rec{{color:#a40;font-size:13px}}.en{{max-width:320px}}input{{font-size:16px;padding:4px;width:240px}}</style>
<h1>Minik Hebrew clips ({len(texts)})</h1>
<p><input id="q" placeholder="Search" oninput="for(const r of document.querySelectorAll('tbody tr'))r.hidden=!r.textContent.includes(this.value)"></p>
<table><tbody>{''.join(rows)}</tbody></table>"""
    (out / page_name).write_text(page, encoding='utf-8')
    print(out / page_name)


APPS = {
    'plus': {'collect': collect, 'clips': REPO / 'Resources' / 'HebrewSpeech',
             'recorded': 'recorded.json', 'texts': 'texts.tsv', 'close': False},
    'mathplus': {'collect': collect_mathplus, 'clips': REPO / 'Resources' / 'HebrewSpeechMath' / 'HebrewSpeech',
                 'recorded': 'recorded-mathplus.json', 'texts': 'texts-mathplus.tsv', 'close': True},
}
APP = APPS['plus']


def approved_clips():
    """{clip name: {text, record, page}} of the clips the owner approved, for the current app (approved.json)."""
    path = HERE / 'approved.json'
    data = json.loads(path.read_text(encoding='utf-8')) if path.exists() else {}
    return data.get('mathplus' if APP is APPS.get('mathplus') else 'plus', {})


def use_app(name):
    global APP, CLIPS, RECORDED
    APP = APPS[name]
    CLIPS, RECORDED = APP['clips'], HERE / APP['recorded']


def main():
    sys.stdout.reconfigure(encoding='utf-8')  # Hebrew in the listings (a Windows console is cp1252)
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--app', choices=sorted(APPS), default='plus')
    commands = parser.add_subparsers(dest='command', required=True)
    commands.add_parser('texts')
    recording = commands.add_parser('record')
    recording.add_argument('--voice', required=True, help='he-IL-HilaNeural or he-IL-AvriNeural')
    recording.add_argument('--per-minute', type=float, default=18, help='requests per minute (free tier allows 20)')
    recording.add_argument('--dry-run', action='store_true',
                           help='list the clips it would record and delete, without Azure')
    commands.add_parser('trim')
    commands.add_parser('review')
    again = commands.add_parser('reencode', help=f'the clips in the app again at {BIT_RATE} kbps, the same takes')
    again.add_argument('--voice', required=True)
    again.add_argument('--out', required=True, help='folder outside the repo; the app is not changed')
    again.add_argument('--per-minute', type=float, default=18)
    args = parser.parse_args()
    use_app(args.app)
    texts = APP['collect']()
    if args.command not in ('record', 'reencode') or (args.command == 'record' and not args.dry_run):
        write_texts(texts)
    if args.command == 'reencode':
        reencode(texts, args.voice, args.app, Path(args.out), args.per_minute)
        return
    if APP is APPS['plus']:
        missing = [k for k in toy_store_part_keys() if k not in read_table(TOY_STORE_PARTS_FILE)]
        if missing:
            print(f'{len(missing)} Toy Store parts have no cut in {TOY_STORE_PARTS_FILE}, e.g. {missing[0]!r}')
    if args.command == 'texts':
        counts = {}
        for entry in texts.values():
            counts[entry['sources'][0]] = counts.get(entry['sources'][0], 0) + 1
        print(f'{len(texts)} texts: ' + ', '.join(f'{n} {s}' for s, n in sorted(counts.items())))
    elif args.command == 'record':
        record(texts, args.voice, args.per_minute, args.dry_run)
    elif args.command == 'trim' and not APP['close']:
        before = sum(p.stat().st_size for p in CLIPS.glob('he-*.mp3'))
        for clip in CLIPS.glob('he-*.mp3'):
            clip.write_bytes(trim(clip.read_bytes()))
        after = sum(p.stat().st_size for p in CLIPS.glob('he-*.mp3'))
        print(f'{before / 1024 / 1024:.1f} MB -> {after / 1024 / 1024:.1f} MB')
    else:
        review(texts)


if __name__ == '__main__':
    main()
