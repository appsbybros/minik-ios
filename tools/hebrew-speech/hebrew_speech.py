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
    'חמש עשרה': '{χa.meʃ.es.ˈʁe|חמש עשרה}', 'שש עשרה': '{ʃeʃ.es.ˈʁe|שש עשרה}', 'שבע עשרה': '{ʃva.es.ˈʁe|שבע עשרה}',
    'שמונה עשרה': '{ʃmo.ne.es.ˈʁe|שמונה עשרה}', 'תשע עשרה': '{tʃa.es.ˈʁe|תשע עשרה}',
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
    for run in STREAK_RUNS:
        add(f'{run} {hebrew("correct answers in a row")}', 'streak', english=f'{run} correct answers in a row')
    for text, record, english in toy_store_texts(hebrew):
        add(text, 'toy store', record=record, english=english)
    parts = read_table(TOY_STORE_PARTS_FILE)
    for part_key, english in toy_store_part_keys().items():
        if part_key in parts:
            add(part_key, 'toy store part', record=parts[part_key], english=english)
    for text, record, english, source in plus_catch_texts(hebrew):  # the catch games, Big · Small · Equal, the bridges
        # A text the app already says elsewhere (a word: מחומש, שמונה, עשר) keeps its recording.
        add(text, source, record=None if key(text) in texts else record, english=english)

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
    for entry in texts.values():
        entry['record'] = overrides.get(entry['text'], respell(entry['text'], respellings))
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


def shorten_quiet(samples, rate, keep_ms):
    """samples with their longest quiet stretch inside the speech cut down to keep_ms (a 5 ms crossfade)."""
    import math
    step = rate // 100
    levels = [math.sqrt(sum(s * s for s in samples[i:i + step]) / step) for i in range(0, len(samples) - step, step)]
    peak = max(levels) or 1
    quiet = [20 * math.log10(level / peak + 1e-9) <= QUIET_DB for level in levels]
    loud = [i for i, q in enumerate(quiet) if not q]
    best, start = (0, 0, 0), None
    for i in range(loud[0], loud[-1] + 1):
        if quiet[i] and start is None:
            start = i
        if not quiet[i] and start is not None:
            best, start = max(best, (i - start, start, i)), None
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


# Azure returns at least 1.8 s, so a short word ends in a second of silence, and the app waits
# for a clip to end before it says the next thing. The tail is cut at whole MP3 frames (this
# format's frames are all 144 bytes, 24 ms), so nothing is re-encoded.
FRAME_BYTES, FRAME_SECONDS, TAIL_SECONDS = 144, 0.024, 0.15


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
    """An MP3 cut close at both ends: Azure's PCM, trimmed, then encoded (needs lameenc)."""
    import array
    import io
    import wave
    with wave.open(io.BytesIO(synthesize(text, voice, region, secret, 'riff-24khz-16bit-mono-pcm'))) as audio:
        rate = audio.getframerate()
        samples = array.array('h', audio.readframes(audio.getnframes()))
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
CUT = re.compile(r'^✂(\d+)-(\d+)(?:/(\d+),(\d+))?(/wav)?✂')
_CUT_SENTENCES = {}  # the whole recordings of this run: several parts are cut out of one sentence


def is_wav(record):
    cut = CUT.match(record)
    return bool(cut and cut.group(5))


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
    piece = samples[int(cut.group(1)) * rate // 1000:int(cut.group(2)) * rate // 1000]
    fade = min(int(0.005 * rate), len(piece) // 2)
    for i in range(fade):
        piece[i] = int(piece[i] * i / fade)
        piece[-1 - i] = int(piece[-1 - i] * i / fade)
    quiet = array.array('h', [0])
    lead = int(cut.group(3)) / 1000 if cut.group(3) else LEAD_SECONDS
    tail = int(cut.group(4)) / 1000 if cut.group(4) else CLOSE_TAIL_SECONDS
    samples = quiet * int(lead * rate) + piece + quiet * int(tail * rate)
    if cut.group(5):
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
        samples = shorten_quiet(samples, rate, int(cut.group(2)))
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
        with wave.open(io.BytesIO(synthesize(said, voice, region, secret, 'riff-24khz-16bit-mono-pcm'))) as audio:
            return audio.getframerate(), array.array('h', audio.readframes(audio.getnframes()))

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
    import lameenc
    encoder = lameenc.Encoder()
    encoder.set_bit_rate(48)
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
    args = parser.parse_args()
    use_app(args.app)
    texts = APP['collect']()
    if not (args.command == 'record' and args.dry_run):
        write_texts(texts)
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
