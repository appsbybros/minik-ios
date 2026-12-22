import AVFoundation
import SwiftUI
import UIKit

// Android fragments/CinemaFragment.kt (0791f93, 93e089f, d0821e4, ecea8bc; Android main f322517): the posters, the
// film and its narration, putting the story in order (dragging, or a tap on a picture and then a place), the feeling
// questions one after the other, the feedback and closing message on the screen, the success screen, the gold stars
// and the speech. CinemaView draws what this model holds; the rules and the layout are CinemaRules and CinemaGeometry.

/// The six texts of the screen, laid out at the layout's scale.
struct CinemaScreenTexts {
    var title: CinemaTextBlock
    var subtitle: CinemaTextBlock
    var name: CinemaTextBlock
    var orderHeading: CinemaTextBlock
    var question: CinemaTextBlock
    var wellDone: CinemaTextBlock
}

/// Where a story picture is drawn: moved from its box (its tray home, or its place once placed) by (x, y), scaled
/// and turned (degrees). Android's translationX/Y, scaleX/Y and rotation, each an animated value.
struct CinemaCardPose: Equatable {
    var x: LetterBridgeChannel = .fixed(0)
    var y: LetterBridgeChannel = .fixed(0)
    var scale: LetterBridgeChannel = .fixed(1)
    var rotation: LetterBridgeChannel = .fixed(0)

    var end: Date { [x.end, y.end, scale.end, rotation.end].max() ?? .distantPast }
}

@MainActor
final class CinemaGame: ObservableObject {
    // Android's constants (seconds).
    static let tickSeconds = 0.08
    static let snapSeconds = 0.23
    static let returnSeconds = 0.26
    static let wrongFlashSeconds = 0.65
    static let toQuestionSeconds = 1.5
    static let toSuccessSeconds = 1.1
    /// A right answer: its feedback starts after the success sound.
    static let feedbackDelaySeconds = 0.45
    /// Between the feedback and the closing message, and between a said text and what comes next.
    static let tellGapSeconds = 0.45
    /// A new question's answers come in this fast.
    static let questionFadeSeconds = 0.22
    /// If the film shows no first frame (a slow device), the narration's clock starts anyway after this.
    static let firstFrameWaitSeconds = 2.5
    static let slideSeconds = 0.45
    /// Android ViewConfiguration's touch slop (8 dp): a smaller move is a tap.
    static let touchSlop: CGFloat = 8

    struct Confetti: Hashable {
        let start: Date
        let seconds: Double
    }

    // MARK: Published state (what the screen shows)

    @Published private(set) var stage: CinemaStage = .select
    @Published private(set) var completed: Set<String>
    @Published private(set) var current: CinemaFilmEntry?
    @Published private(set) var layout: CinemaLayout?
    @Published private(set) var texts: CinemaScreenTexts?
    @Published private(set) var locale: InterfaceLocaleID = .english
    /// Changes whenever the session changes (its places, its question).
    @Published private(set) var revision = 0
    @Published private(set) var playing = false
    /// The child paused the film with a tap on it, or the app went away while it played: the film, its voice and its
    /// clock stand still (`playing` stays true); a tap on the film goes on from the same moment (Android `paused`).
    @Published private(set) var paused = false
    /// The play button over the film (it is not playing, or it is paused).
    @Published private(set) var showPlay = false
    @Published private(set) var speakerShown = false
    /// The first viewing: how far the screen and the film's name sit lower (points); it slides up for the activity.
    @Published private(set) var filmShift: LetterBridgeChannel = .fixed(0)
    /// The film's name pill and its text (hidden while the screen slides up).
    @Published private(set) var showName = true
    @Published private(set) var telling = false
    @Published private(set) var busy = false
    /// The feedback or closing message on the cinema screen, and its fade-in.
    @Published private(set) var caption: String?
    @Published private(set) var captionAlpha: LetterBridgeChannel = .fixed(1)
    // Ordering.
    @Published private(set) var poses: [Int: CinemaCardPose] = [:]
    @Published private(set) var chosen: Int?
    @Published private(set) var dragging: Int?
    @Published private(set) var highlighted: Set<Int> = []
    @Published private(set) var wrongPlace: Int?
    /// A picture on its way to its place (it is drawn over the others).
    @Published private(set) var snapping: Int?
    // Questions.
    @Published private(set) var rightEmotion: String?
    @Published private(set) var emotionRotations: [String: LetterBridgeChannel] = [:]
    @Published private(set) var emotionsAlpha: LetterBridgeChannel = .fixed(1)
    // Success.
    @Published private(set) var successStart: Date?
    @Published private(set) var confetti: Confetti?
    /// True while something moves (the screen redraws every frame until then).
    @Published private(set) var animating = false
    /// Changes when the posters go back to their top (Choose another film).
    @Published private(set) var shelfReset = 0

    var onAnswer: (CinemaAnswer) -> Void = { _ in }

    let films: [CinemaFilmEntry]
    let library: CinemaLibrary?
    /// The films' language: "he" or "en" (CinemaFilms.contentLanguage).
    let contentLanguage: String
    let player = CinemaFilmPlayer()

    private let progressStore: CinemaProgressStoring
    private let voice = CinemaVoice()
    private let sounds = LanguageFeedbackSoundPlayer()
    private let speaks: Bool
    private var random: ToyStoreSeededRandom
    private var tasks: [Task<Void, Never>] = []
    private var tickTask: Task<Void, Never>?
    private var animationEnd = Date.distantPast
    private var size: CGSize = .zero
    private var fontScale: CGFloat = 1

    private(set) var session: CinemaSession?
    /// The last game's answer orders, per question (the next game mixes them differently).
    private var lastOptionOrders: [[String]]?

    // The film and its narration.
    private var filmEnded = false
    private var clockStarted = false
    private var lastFilmMs = 0
    private var filmHeld = false
    private var endedAt = Date()
    private(set) var narration: CinemaNarrationTimeline?
    private(set) var narrationLanguage = "en"
    private var speechGeneration = 0
    private var viewings = 0
    private var pausedAt = Date()
    /// The story was completed during Watch again: the question is read when the film and its narration end.
    private var questionPending = false
    private var sliding = false
    private var tellFinished: Set<Int> = []
    /// The QA screens keep a told text on the cinema screen until they are captured.
    private var qaHoldsCaption = false

    // Dragging.
    private var moved = false
    /// A touch that began when the picture could not be taken (it stays ignored until it ends).
    private var rejectedTouch: Int?
    private var dragBase: CGSize = .zero

    // Learning Progress: the pictures already dropped wrong in this game, the feelings tried for this question.
    private var wrongPictures: Set<Int> = []
    private var questionFor: Int?
    private var triedFeelings: Set<String> = []

    /// `seed` makes the games again (the QA screens); `speaks` false keeps the QA screens quiet.
    init(
        learnedLanguage: LanguageIdentifier,
        englishOnly: Bool,
        progressStore: CinemaProgressStoring,
        library: CinemaLibrary? = CinemaLibrary.bundled,
        seed: UInt64? = nil,
        speaks: Bool = true
    ) {
        self.library = library
        self.films = library?.films() ?? []
        self.contentLanguage = CinemaFilms.contentLanguage(englishOnly: englishOnly, learnedLanguage: learnedLanguage.rawValue)
        self.progressStore = progressStore
        self.speaks = speaks
        self.random = ToyStoreSeededRandom(seed: seed ?? UInt64.random(in: 1...UInt64.max))
        self.completed = CinemaRules.parseCompleted(progressStore.load())
        player.onEnded = { [weak self] in self?.onFilmEnded() }
    }

    var copy: CinemaCopy { CinemaCopy(locale: locale) }
    var isRTL: Bool { locale.layoutDirection == .rightToLeft }

    // MARK: The screen

    func update(size: CGSize, fontScale: CGFloat, locale: InterfaceLocaleID) {
        guard size != self.size || fontScale != self.fontScale || locale != self.locale || layout == nil else { return }
        self.size = size
        self.fontScale = fontScale
        self.locale = locale
        applyLayout()
    }

    /// Android onDestroyView: the film, the voice, the timers and the sounds stop.
    func stop() {
        stopFilm()
        voice.stop()
        tasks.forEach { $0.cancel() }
        tasks.removeAll()
        sounds.stop()
        player.unload()
    }

    /// Android onPause: a playing film pauses; back in the app it waits, paused, for a tap to go on.
    func appWentAway() {
        if playing { pauseFilm() }
    }

    func appCameBack() {}

    private func after(_ seconds: Double, _ action: @escaping @MainActor (CinemaGame) -> Void) {
        let task = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(max(0, seconds) * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            action(self)
        }
        tasks.append(task)
        tasks.removeAll { $0.isCancelled }
    }

    /// Keeps the screen redrawing until `end`.
    private func animate(until end: Date) {
        if end > animationEnd { animationEnd = end }
        animating = true
        after(max(0, animationEnd.timeIntervalSinceNow) + 0.05) { game in
            if Date() >= game.animationEnd, game.successStart == nil { game.animating = false }
        }
    }

    // MARK: A film: watching, ordering, the questions

    func startFilm(_ entry: CinemaFilmEntry) {
        guard stage == .select || stage == .success else { return }
        stopFilm()
        current = entry
        guard let game = CinemaSession(film: entry.film, random: &random, previousOrders: lastOptionOrders) else { return }
        session = game
        lastOptionOrders = game.optionOrders.map { $0.map(\.emotion) }
        chosen = nil
        dragging = nil
        busy = false
        telling = false
        questionPending = false
        caption = nil
        poses = [:]
        highlighted = []
        wrongPlace = nil
        snapping = nil
        rightEmotion = nil
        emotionRotations = [:]
        emotionsAlpha = .fixed(1)
        successStart = nil
        animating = false
        wrongPictures = []
        questionFor = nil
        triedFeelings = []
        revision += 1
        layout = nil
        showStage(.watch)
        playFilm()
    }

    /// Plays the film from its start with its narration (the first time, and on Watch again). Placed pictures stay.
    private func playFilm() {
        guard let entry = current, let session else { return }
        voice.stop()
        speechGeneration += 1
        session.startViewing()
        playing = true
        paused = false
        filmEnded = false
        clockStarted = false
        lastFilmMs = 0
        filmHeld = false
        narrationLanguage = contentSpeechLanguage()
        let film = entry.film
        narration = CinemaNarrationTimeline(startsMs: film.narration.map(\.atMs), joined: joinedNarration(film.narration))
        showPlay = false
        updateSpeaker()
        viewings += 1
        let viewing = viewings
        // Its end stays on the screen while the last sentence is still told.
        player.load(entry.videoURL)
        player.play(fromStart: true)
        after(Self.firstFrameWaitSeconds) { game in
            if viewing == game.viewings { game.clockStarted = true }
        }
        startTicking()
    }

    private func startTicking() {
        tickTask?.cancel()
        tickTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, self.playing, !self.paused else { return }
                self.tick()
                try? await Task.sleep(nanoseconds: UInt64(Self.tickSeconds * 1_000_000_000))
            }
        }
    }

    /// The film's clock (ms): its position while it plays; after its end, the time since then added to its length.
    private func filmClock() -> Int {
        if filmEnded { return lastFilmMs + Int(Date().timeIntervalSince(endedAt) * 1000) }
        if !clockStarted { return 0 }
        // At its end the player may report 0 for a moment: never let the clock go back.
        let position = player.positionMs
        if position > lastFilmMs { lastFilmMs = position }
        return lastFilmMs
    }

    private func tick() {
        guard playing, !paused, let timeline = narration else { return }
        // Android's first-frame callback: the film is showing its pictures.
        if !clockStarted, player.ready, player.positionMs > 0 { clockStarted = true }
        let now = filmClock()
        if let due = timeline.due(now) { sayNarration(due) }
        // A sentence longer than the film's time for it: the film waits for the voice, then goes on.
        let wait = !filmEnded && timeline.filmMustWait(now)
        if wait && !filmHeld {
            filmHeld = true
            player.pause()
        } else if !wait && filmHeld {
            releaseHold()
        }
        if filmEnded && timeline.isDone {
            filmFinished()
        }
    }

    private func releaseHold() {
        guard filmHeld else { return }
        filmHeld = false
        player.resume()
    }

    /// Which sentences go on after a comma and are said in one breath with the one before (CinemaNarrationTimeline).
    /// Android joins them only when its voice tells where it is in a sentence; here the device's voice always does,
    /// and in a recorded clip the comma's pause tells it (CinemaVoiceTiming).
    private func joinedNarration(_ sentences: [CinemaSentence]) -> [Bool] {
        sentences.indices.map { i in
            guard i > 0 else { return false }
            let before = sentences[i - 1].text[narrationLanguage]
            return before.replacingOccurrences(of: "\\s+$", with: "", options: .regularExpression).hasSuffix(",")
        }
    }

    private func sayNarration(_ index: Int) {
        guard let entry = current, let timeline = narration else { return }
        timeline.started(index)
        speechGeneration += 1
        let generation = speechGeneration
        let parts = timeline.group(index)
        let lines = parts.map { entry.film.narration[$0].text[narrationLanguage] }
        let reachPart: (CinemaGame) -> Void = { _ in
            timeline.reached(timeline.next)
        }
        let done: (CinemaGame) -> Void = { game in
            guard generation == game.speechGeneration, timeline.speaking == index, game.narration === timeline else { return }
            // A joined part the voice never said it reached was still said, in the same breath.
            while parts.contains(timeline.next) { reachPart(game) }
            timeline.finished(index, nowMs: game.filmClock())
            // The film goes on at once (the next sentence then waits its short gap on the running film).
            if game.playing { game.releaseHold() }
        }
        if speaks {
            voice.say(lines, languageTag: CinemaVoice.contentTag(narrationLanguage), reached: { [weak self] part in
                guard let self, generation == self.speechGeneration, timeline.speaking == index else { return }
                while parts.contains(timeline.next), timeline.next - index <= part { reachPart(self) }
            }, done: { [weak self] in
                if let self { done(self) }
            })
        }
        // A voice that never answers must not stop the story; with no voice at all the film goes on at its own pace.
        let text = lines.joined(separator: " ")
        let patience = canSay(CinemaVoice.contentTag(narrationLanguage)) ? CinemaNarrationTimeline.patienceMs(text) : CinemaNarrationTimeline.silentMs
        after(Double(patience) / 1000) { done($0) }
    }

    private func onFilmEnded() {
        guard playing, !filmEnded else { return }
        filmEnded = true
        endedAt = Date()
    }

    /// The film and its last sentence are over: the first time, the ordering activity appears.
    private func filmFinished() {
        playing = false
        tickTask?.cancel()
        tickTask = nil
        player.showFirstFrame()
        showPlay = true
        updateSpeaker()
        if stage == .watch {
            session?.viewingFinished()
            slideUpThen { game in
                game.showStage(.order)
                game.after(0.35) { if $0.stage == .order && !$0.playing { $0.speakInstruction() } }
            }
        } else if questionPending && stage == .emotion {
            questionPending = false
            after(0.35) { if $0.stage == .emotion && !$0.playing { $0.speakInstruction() } }
        }
    }

    /// The screen slides up from the middle (the first viewing) to its place over the activity, then `next`.
    private func slideUpThen(_ next: @escaping @MainActor (CinemaGame) -> Void) {
        sliding = true
        showName = false
        let now = Date()
        filmShift = .tween(from: filmShift.value(at: now), to: 0, start: now, duration: Self.slideSeconds, easing: .decelerate)
        animate(until: now.addingTimeInterval(Self.slideSeconds))
        after(Self.slideSeconds) { game in
            guard game.sliding else { return }
            game.sliding = false
            game.showName = true
            next(game)
        }
    }

    func watchAgain() {
        guard session?.canWatchAgain == true, stage != .success, !telling else { return }
        playFilm()
    }

    /// A tap on the film (the owner, 2026-12-21: "you can't stop the film; a tap starts it from the beginning"): while
    /// it plays, it pauses or goes on from the same moment; once it is over, it plays again (when the game offers that).
    func tapScreen() {
        if telling { return }
        if playing && paused {
            continueFilm()
        } else if playing {
            pauseFilm()
        } else {
            watchAgain()
        }
    }

    /// The film, its voice and its clock stand still; the sentence being said is said again when it goes on.
    private func pauseFilm() {
        guard playing, !paused else { return }
        paused = true
        pausedAt = Date()
        tickTask?.cancel()
        tickTask = nil
        // The voice stops: its late "done" (and the wait for a silent voice) belong to the sentence it stopped.
        speechGeneration += 1
        voice.stop()
        narration?.interrupt()
        filmHeld = false
        player.pause()
        showPlay = true
    }

    /// Goes on from where the film was paused: the cut-off sentence again from its start, then the rest.
    private func continueFilm() {
        guard playing, paused else { return }
        paused = false
        let now = Date()
        // The paused time is not the film's: after its end its clock counts on from where it stood.
        if filmEnded { endedAt = endedAt.addingTimeInterval(now.timeIntervalSince(max(pausedAt, endedAt))) }
        showPlay = false
        if !filmEnded { player.resume() }
        startTicking()
    }

    /// VoiceOver's name for the film: pause it while it plays, go on while paused, else watch it again.
    var screenLabel: String {
        if playing && paused { return copy.continueFilm }
        if playing { return copy.pauseFilm }
        return copy.watchAgain
    }

    /// Stops the film and the narration (leaving the film, closing the game).
    private func stopFilm() {
        tickTask?.cancel()
        tickTask = nil
        filmHeld = false
        speechGeneration += 1
        if playing { voice.stop() }
        playing = false
        paused = false
        player.stop()
    }

    // MARK: Screens

    private func showStage(_ next: CinemaStage) {
        stage = next
        if next != .emotion { caption = nil }
        if next != .watch { sliding = false }
        showName = true
        updateSpeaker()
        applyLayout()
    }

    /// The speaker repeats the screen's instruction (or the question); while the film plays, while the narrator tells
    /// a feedback or the closing message, and on the success screen it is hidden.
    private func updateSpeaker() {
        speakerShown = !playing && !telling && stage != .watch && stage != .success
    }

    /// The text sizes of Android's TextViews (sp).
    static func baseSize(_ text: CinemaText) -> CGFloat {
        switch text {
        case .title: return 23
        case .subtitle: return 24
        case .name: return 19
        case .orderHeading: return 20
        case .question: return 18
        case .wellDone: return 28
        }
    }

    /// android:lineSpacingExtra (the question's 2 dp).
    static func lineSpacing(_ text: CinemaText) -> CGFloat { text == .question ? 2 : 0 }

    private func strings(_ text: CinemaText) -> [String] {
        let copy = self.copy
        switch text {
        case .title: return [copy.title]
        case .subtitle: return [copy.chooseFilm]
        case .name: return [current?.film.name[contentLanguage] ?? ""]
        case .orderHeading: return [copy.putInOrder]
        case .question:
            // The question's pill is as tall as the film's tallest question, so nothing moves between questions.
            let all = current?.film.questions.map { $0.question[contentLanguage] } ?? []
            return all + [session?.question.question[contentLanguage] ?? ""]
        case .wellDone: return [copy.wellDone]
        }
    }

    private func font(_ text: CinemaText, scale: CGFloat) -> UIFont {
        ToyStoreFonts.bold(Self.baseSize(text) * scale * fontScale)
    }

    /// Places everything from CinemaGeometry for the current screen size and film, measuring the real texts.
    private func applyLayout() {
        guard size.width > 0, size.height > 0 else { return }
        let film = current?.film
        var cache: [String: CGFloat] = [:]
        let l = CinemaGeometry.layout(
            width: size.width,
            height: size.height,
            rtl: isRTL,
            pictures: film?.pictureCount ?? CinemaFilms.maxPictures,
            options: session?.options.count ?? 3,
            films: films.count,
            fewestOptions: film?.questions.map(\.options.count).min() ?? 3
        ) { [self] text, width, scale in
            let key = "\(text)|\(width)|\(scale)"
            if let known = cache[key] { return known }
            let f = font(text, scale: scale)
            let spacing = Self.lineSpacing(text)
            let height = strings(text).map { string -> CGFloat in
                let lines = CGFloat(CinemaTextBlock.breakLines(string, font: f, width: max(1, width)).count)
                return lines * (f.ascender - f.descender) + max(0, lines - 1) * spacing
            }.max() ?? 0
            cache[key] = height
            return height
        }
        func block(_ text: CinemaText, _ width: CGFloat) -> CinemaTextBlock {
            CinemaTextBlock.make(strings(text).last ?? "", font: font(text, scale: l.scale), maxWidth: width, lineSpacing: Self.lineSpacing(text))
        }
        texts = CinemaScreenTexts(
            title: block(.title, l.title.width),
            subtitle: block(.subtitle, l.subtitle.width),
            name: block(.name, l.name.width),
            orderHeading: block(.orderHeading, l.orderHeading.width),
            question: block(.question, l.question.width),
            wellDone: block(.wellDone, l.successTitle.width)
        )
        layout = l
        // The first viewing: the screen in the middle (unless it is sliding up now).
        if !sliding { filmShift = .fixed(stage == .watch ? l.watchShift : 0) }
        // A card being dragged keeps its place under the finger; the others go to their boxes.
        for picture in poses.keys where picture != dragging {
            poses[picture] = CinemaCardPose()
        }
        if snapping != nil { snapping = nil }
    }

    // MARK: Ordering: dragging, or a tap on a picture and then on a place

    func trayIndex(of picture: Int) -> Int? { session?.tray.firstIndex(of: picture) }

    func isPlaced(_ picture: Int) -> Bool { session?.order.isPlaced(picture) ?? false }

    /// Placed and laid out in its place (on its way there it is still drawn from its tray home, as on Android).
    func standsInPlace(_ picture: Int) -> Bool { isPlaced(picture) && snapping != picture }

    /// The box a story picture stands in: its place once placed, otherwise its tray home.
    func box(of picture: Int) -> CinemaBox? {
        guard let l = layout else { return nil }
        if standsInPlace(picture), picture < l.places.count { return l.places[picture] }
        guard let index = trayIndex(of: picture), index < l.tray.count else { return nil }
        return l.tray[index]
    }

    func pose(_ picture: Int) -> CinemaCardPose { poses[picture] ?? CinemaCardPose() }

    func dragChanged(_ picture: Int, translation: CGSize) {
        if dragging == nil {
            // Android starts a drag on the touch's first moment only (ACTION_DOWN).
            if rejectedTouch == picture { return }
            guard stage == .order, !busy, !isPlaced(picture) else {
                rejectedTouch = picture
                return
            }
            dragging = picture
            moved = false
            // Android: animate().cancel() leaves the picture where it is; the finger moves it from there.
            let now = Date()
            let p = pose(picture)
            dragBase = CGSize(width: p.x.value(at: now), height: p.y.value(at: now))
            poses[picture] = CinemaCardPose(x: .fixed(dragBase.width), y: .fixed(dragBase.height),
                                            scale: .fixed(p.scale.value(at: now)), rotation: .fixed(0))
        }
        guard dragging == picture else { return }
        let tx = dragBase.width + translation.width
        let ty = dragBase.height + translation.height
        if !moved {
            let p = pose(picture)
            let now = Date()
            if hypot(tx - p.x.value(at: now), ty - p.y.value(at: now)) < Self.touchSlop { return }
            moved = true
            if chosen == picture { chosen = nil } else { choose(nil) }
            highlighted = []
            let start = Date()
            var lifted = pose(picture)
            lifted.scale = .tween(from: lifted.scale.value(at: start), to: 1.08, start: start, duration: 0.09, easing: .accelerateDecelerate)
            poses[picture] = lifted
            animate(until: start.addingTimeInterval(0.09))
        }
        var p = pose(picture)
        p.x = .fixed(tx)
        p.y = .fixed(ty)
        poses[picture] = p
        let over = placeUnder(picture)
        highlighted = over.map { [$0] } ?? []
    }

    func dragEnded(_ picture: Int) {
        if rejectedTouch == picture { rejectedTouch = nil }
        guard dragging == picture else { return }
        dragging = nil
        highlighted = []
        if busy || stage != .order {
            // Android bug: its touch listener ignores the touch's end while the game is busy (a second finger put the
            // chosen picture in a place), so the picture stayed where the finger left it and `dragging` was never
            // cleared: every later drag was refused until a new film. Here the picture goes home.
            returnHome(picture, animate: moved)
        } else if !moved {
            // A tap chooses the picture (again: lets it go); then a tap on a place puts it there.
            returnHome(picture, animate: false)
            choose(chosen == picture ? nil : picture)
        } else if let target = placeUnder(picture) {
            dropOn(picture, place: target)
        } else {
            returnHome(picture, animate: true)
        }
    }

    /// A touch that ended without its end (Android ACTION_CANCEL).
    func dragCancelled(_ picture: Int) {
        if rejectedTouch == picture { rejectedTouch = nil }
        guard dragging == picture else { return }
        dragging = nil
        highlighted = []
        returnHome(picture, animate: true)
    }

    /// VoiceOver and the tap on a place: a chosen picture goes to the place.
    func tapPlace(_ place: Int) {
        guard let picture = chosen else { return }
        dropOn(picture, place: place)
    }

    /// VoiceOver: chooses a picture (or lets it go), as a tap does.
    func tapCard(_ picture: Int) {
        guard stage == .order, !busy, !isPlaced(picture), dragging == nil else { return }
        choose(chosen == picture ? nil : picture)
    }

    private func choose(_ picture: Int?) {
        let now = Date()
        if let old = chosen, old != picture {
            var p = pose(old)
            p.y = .tween(from: p.y.value(at: now), to: 0, start: now, duration: 0.12, easing: .accelerateDecelerate)
            poses[old] = p
        }
        chosen = picture
        if let picture {
            var p = pose(picture)
            p.y = .tween(from: p.y.value(at: now), to: -6, start: now, duration: 0.12, easing: .accelerateDecelerate)
            poses[picture] = p
        }
        animate(until: now.addingTimeInterval(0.12))
        if let order = session?.order, picture != nil {
            highlighted = Set(order.emptyPlaces)
        } else {
            highlighted = []
        }
    }

    /// The empty place nearest the dragged picture's middle, if the picture is over it (generously, for small fingers).
    private func placeUnder(_ picture: Int) -> Int? {
        guard let l = layout, let order = session?.order, let index = trayIndex(of: picture), index < l.tray.count else { return nil }
        let home = l.tray[index]
        let now = Date()
        let p = pose(picture)
        let x = home.centerX + p.x.value(at: now)
        let y = home.centerY + p.y.value(at: now)
        return order.emptyPlaces
            .filter { place in
                let b = l.places[place]
                return x >= b.left - 0.35 * b.width && x <= b.right + 0.35 * b.width
                    && y >= b.top - 0.6 * b.height && y <= b.bottom + 0.6 * b.height
            }
            .min { hypot(x - l.places[$0].centerX, y - l.places[$0].centerY) < hypot(x - l.places[$1].centerX, y - l.places[$1].centerY) }
    }

    /// A picture dropped on a place: its own place keeps it (a success sound); another place sends it back.
    private func dropOn(_ picture: Int, place: Int) {
        guard let game = session, let entry = current, let l = layout, !busy, stage == .order else { return }
        choose(nil)
        guard let result = try? game.drop(picture: picture, place: place) else { return }
        revision += 1
        if result == .taken {
            returnHome(picture, animate: true)
            return
        }
        busy = true
        let firstTry = !wrongPictures.contains(picture)
        onAnswer(CinemaAnswer(kind: .order(film: entry.film.id), correct: result != .wrong, firstTry: firstTry,
                              countsInLearningProgress: true, language: contentLanguage))
        if result == .wrong {
            wrongPictures.insert(picture)
            wrongDrop(picture, place: place)
            return
        }
        guard let index = trayIndex(of: picture) else { return }
        let home = l.tray[index]
        let goal = l.places[place]
        let now = Date()
        var p = pose(picture)
        p.x = .tween(from: p.x.value(at: now), to: goal.centerX - home.centerX, start: now, duration: Self.snapSeconds, easing: .overshoot(1.1))
        p.y = .tween(from: p.y.value(at: now), to: goal.centerY - home.centerY, start: now, duration: Self.snapSeconds, easing: .overshoot(1.1))
        p.scale = .tween(from: p.scale.value(at: now), to: home.width > 0 ? goal.width / home.width : 1, start: now, duration: Self.snapSeconds, easing: .overshoot(1.1))
        p.rotation = .fixed(0)
        poses[picture] = p
        snapping = picture
        animate(until: now.addingTimeInterval(Self.snapSeconds))
        // Placed now (the rules), drawn in its place when the move ends.
        after(Self.snapSeconds) { $0.rightDrop(picture) }
    }

    /// Placed: laid out in its place, with the place's number on its corner.
    private func rightDrop(_ picture: Int) {
        poses[picture] = CinemaCardPose()
        snapping = nil
        revision += 1
        sounds.play(.correct)
        if session?.order.isComplete == true {
            after(0.25) { $0.sounds.play(.streak) }
            startConfetti(seconds: 1.4)
            after(Self.toQuestionSeconds) { $0.enterQuestion() }
        } else {
            busy = false
        }
    }

    private func wrongDrop(_ picture: Int, place: Int) {
        wrongPlace = place
        after(Self.wrongFlashSeconds) { game in
            if game.wrongPlace == place { game.wrongPlace = nil }
        }
        // Gently back to the tray, with a little wobble; the child tries again.
        let now = Date()
        var p = pose(picture)
        p.x = .tween(from: p.x.value(at: now), to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate)
        p.y = .tween(from: p.y.value(at: now), to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate)
        p.scale = .tween(from: p.scale.value(at: now), to: 1, start: now, duration: Self.returnSeconds, easing: .decelerate)
        p.rotation = .keyframes(values: [0, -7, 7, -3.5, 3.5, 0], start: now.addingTimeInterval(Self.returnSeconds),
                                duration: 0.36, easing: .accelerateDecelerate)
        poses[picture] = p
        animate(until: now.addingTimeInterval(Self.returnSeconds + 0.36))
        after(Self.returnSeconds) { $0.busy = false }
    }

    private func returnHome(_ picture: Int, animate: Bool) {
        if animate {
            let now = Date()
            var p = pose(picture)
            p.x = .tween(from: p.x.value(at: now), to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate)
            p.y = .tween(from: p.y.value(at: now), to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate)
            p.scale = .tween(from: p.scale.value(at: now), to: 1, start: now, duration: Self.returnSeconds, easing: .decelerate)
            p.rotation = .tween(from: p.rotation.value(at: now), to: 0, start: now, duration: Self.returnSeconds, easing: .decelerate)
            poses[picture] = p
            self.animate(until: now.addingTimeInterval(Self.returnSeconds))
        } else {
            poses[picture] = CinemaCardPose()
        }
    }

    // MARK: The feeling questions

    private func enterQuestion() {
        guard let game = session, stage == .order, (try? game.toQuestion()) != nil else { return }
        busy = false
        rightEmotion = nil
        revision += 1
        showStage(.emotion)
        // During Watch again the question waits for the film and its narration to end.
        if playing { questionPending = true } else { speakInstruction() }
    }

    func answer(_ emotion: String) {
        guard let game = session, let entry = current, stage == .emotion, !busy, !telling else { return }
        let asked = game.question
        if questionFor != game.questionIndex {
            questionFor = game.questionIndex
            triedFeelings = []
        }
        let isNew = triedFeelings.insert(emotion).inserted
        guard let right = try? game.answer(emotion) else { return }
        onAnswer(CinemaAnswer(kind: .feeling(answer: asked.answer, chosen: emotion), correct: right,
                              firstTry: isNew && triedFeelings.count == 1, countsInLearningProgress: isNew, language: contentLanguage))
        revision += 1
        if right {
            busy = true
            telling = true
            updateSpeaker()
            rightEmotion = emotion
            sounds.play(.correct)
            // The film counts as completed only with the story in order and every question answered.
            let finished = game.isComplete
            if finished { saveCompleted(entry.film.id) }
            let toTell = [asked.feedback, finished ? entry.film.closing : nil].compactMap { $0 }
            let then: @MainActor (CinemaGame) -> Void = { finished ? $0.showSuccess() : $0.nextQuestion() }
            if toTell.isEmpty {
                // No feedback (The Birthday Gift): the success screen (or the next question) after a moment.
                after(Self.toSuccessSeconds) { if $0.current == entry { then($0) } }
            } else {
                let generation = speechGeneration
                after(Self.feedbackDelaySeconds) { game in
                    if game.current == entry, generation == game.speechGeneration { game.tell(toTell, then) }
                }
            }
        } else {
            let now = Date()
            emotionRotations[emotion] = .keyframes(values: [0, -6, 6, -3, 3, 0], start: now, duration: 0.38, easing: .accelerateDecelerate)
            animate(until: now.addingTimeInterval(0.38))
        }
    }

    /// The narrator says `texts` one after the other in the film's language (a right answer's feedback, then the
    /// closing message), each shown on the cinema screen while it is said; then `then`.
    private func tell(_ texts: [CinemaTexts], _ then: @escaping @MainActor (CinemaGame) -> Void) {
        guard let text = texts.first else {
            then(self)
            return
        }
        let language = contentSpeechLanguage()
        if caption == nil {
            let now = Date()
            captionAlpha = .tween(from: 0, to: 1, start: now, duration: 0.2, easing: .accelerateDecelerate)
            animate(until: now.addingTimeInterval(0.2))
        }
        caption = text[contentLanguage]
        showPlay = false
        speechGeneration += 1
        let generation = speechGeneration
        let rest = Array(texts.dropFirst())
        let next: (CinemaGame) -> Void = { game in
            guard generation == game.speechGeneration, !game.tellFinished.contains(generation) else { return }
            game.tellFinished.insert(generation)
            game.after(Self.tellGapSeconds) { if generation == $0.speechGeneration { $0.tell(rest, then) } }
        }
        // The question may still be being read when the child answers: the feedback comes at once, not after it.
        voice.stop()
        let said = text[language]
        if speaks {
            voice.say([said], languageTag: CinemaVoice.contentTag(language), done: { [weak self] in
                if let self { next(self) }
            })
        }
        // With no voice the text stays on the screen about as long as it would take to say it. A working voice is
        // waited for well past that (the closing messages are long), so its end is never cut by the next screen.
        var wait = canSay(CinemaVoice.contentTag(language)) ? 4.0 + 0.12 * Double(said.utf16.count) : Double(CinemaNarrationTimeline.patienceMs(said)) / 1000
        if qaHoldsCaption { wait = 600 }
        after(wait) { next($0) }
    }

    /// After a right answer and its feedback: the next question, with its own answers in their own order.
    private func nextQuestion() {
        guard let game = session, stage == .emotion, game.questionAnswered, (try? game.nextQuestion()) != nil else { return }
        rightEmotion = nil
        emotionRotations = [:]
        caption = nil
        showPlay = !playing || paused
        telling = false
        busy = false
        revision += 1
        showStage(.emotion)
        let now = Date()
        emotionsAlpha = .tween(from: 0, to: 1, start: now, duration: Self.questionFadeSeconds, easing: .accelerateDecelerate)
        animate(until: now.addingTimeInterval(Self.questionFadeSeconds))
        speakInstruction()
    }

    private func saveCompleted(_ id: String) {
        progressStore.save(CinemaRules.withCompleted(progressStore.load(), id))
        completed.insert(id)
    }

    // MARK: Success

    private func showSuccess() {
        stopFilm()
        voice.stop()
        showStage(.success)
        let now = Date()
        successStart = now
        animating = true
        sounds.play(.streak)
        startConfetti(seconds: 2.5)
        busy = false
        telling = false
        updateSpeaker()
    }

    /// The success layer's fade (250 ms) and the panel's pop (0.85 to 1, overshoot 1.4, 320 ms).
    func successAppearance(at date: Date) -> (alpha: CGFloat, scale: CGFloat) {
        guard let start = successStart else { return (1, 1) }
        let t = date.timeIntervalSince(start)
        let alpha = LetterBridgeEasing.accelerateDecelerate.value(CGFloat(t / 0.25))
        let scale = 0.85 + 0.15 * LetterBridgeEasing.overshoot(1.4).value(CGFloat(t / 0.32))
        return (alpha, scale)
    }

    /// Minik jumps for joy until the success screen closes (140 ms squash, 280 ms up 0.12 of its height, 280 ms down).
    func minikHop(at date: Date, height: CGFloat) -> (y: CGFloat, scaleX: CGFloat, scaleY: CGFloat) {
        guard let start = successStart else { return (0, 1, 1) }
        let period = 0.7
        let t = date.timeIntervalSince(start).truncatingRemainder(dividingBy: period)
        let ease = LetterBridgeEasing.accelerateDecelerate
        let jump = 0.12 * height
        if t < 0.14 {
            let k = ease.value(CGFloat(t / 0.14))
            return (0, 1 + 0.04 * k, 1 - 0.08 * k)
        } else if t < 0.42 {
            let k = ease.value(CGFloat((t - 0.14) / 0.28))
            return (-jump * k, 1.04 - 0.04 * k, 0.92 + 0.08 * k)
        }
        let k = ease.value(CGFloat((t - 0.42) / 0.28))
        return (-jump * (1 - k), 1, 1)
    }

    func playAgain() {
        guard let entry = current, stage == .success else { return }
        startFilm(entry)
    }

    func chooseAnotherFilm() {
        guard stage == .success else { return }
        stopFilm()
        current = nil
        session = nil
        successStart = nil
        animating = false
        poses = [:]
        revision += 1
        showStage(.select)
        shelfReset += 1
    }

    private func startConfetti(seconds: Double) {
        let burst = Confetti(start: Date(), seconds: seconds)
        confetti = burst
        after(ToyStoreConfettiView.lifetime(seconds: seconds)) { game in
            if game.confetti == burst { game.confetti = nil }
        }
    }

    // MARK: Speech

    private func canSay(_ languageTag: String) -> Bool { speaks && CinemaVoice.canSay(languageTag) }

    /// The language the film's texts are said in: the film's, or English when the device cannot say Hebrew.
    private func contentSpeechLanguage() -> String {
        if contentLanguage == "en" || !speaks { return contentLanguage }
        return CinemaVoice.canSay(CinemaVoice.contentTag("he")) ? "he" : "en"
    }

    /// The speaker button and each screen's start: "Choose a film" and the ordering instruction in the menu's language
    /// (English when the device has no voice for it); on the questions, the question now asked in the film's language.
    func speakInstruction() {
        guard speaks, !playing, !telling else { return }
        switch stage {
        case .emotion:
            guard let asked = session?.question else { return }
            voice.stop()
            let language = contentSpeechLanguage()
            voice.say([asked.question[language]], languageTag: CinemaVoice.contentTag(language))
        case .select, .order:
            let spoken = ToyStoreSpeech.spokenLocale(for: locale)
            let copy = CinemaCopy(locale: spoken)
            voice.say([stage == .select ? copy.chooseFilm : copy.putInOrder], languageTag: spoken.rawValue)
        case .watch, .success:
            break
        }
    }

    // MARK: QA screens (CinemaQAScene)

    func qaStart(_ id: String) {
        guard let entry = films.first(where: { $0.film.id == id }) ?? films.first else { return }
        startFilm(entry)
    }

    /// The film paused as by a tap. Never a toggle: the simulator may take the app's focus for a moment at launch,
    /// which pauses the film already (appWentAway), and a tap would then play it on (the iPad run of 2026-12-21).
    func qaPause() {
        if playing && !paused { pauseFilm() }
    }

    /// The ordering activity at once, with the first `placed` pictures in their places and the film stopped.
    func qaOrder(placed: Int) {
        guard let game = session else { return }
        stopFilm()
        showPlay = true
        game.viewingFinished()
        for picture in 0..<min(placed, game.film.pictureCount) { _ = try? game.drop(picture: picture, place: picture) }
        revision += 1
        showStage(.order)
    }

    /// A picture dropped on the wrong place (it flashes red and goes back).
    func qaWrongDrop() {
        guard let game = session, let place = game.order.emptyPlaces.first,
              let picture = game.order.emptyPlaces.dropFirst().first else { return }
        dropOn(picture, place: place)
    }

    /// A picture chosen by a tap (lifted, the empty places glowing).
    func qaChoose() {
        guard let game = session, let picture = game.order.emptyPlaces.first else { return }
        choose(picture)
    }

    /// The question `index` (0-based), its answers on the screen.
    func qaQuestion(_ index: Int) {
        guard let game = session, index < game.film.questions.count else { return }
        qaOrder(placed: game.film.pictureCount)
        guard (try? game.toQuestion()) != nil else { return }
        for _ in 0..<index {
            _ = try? game.answer(game.question.answer)
            _ = try? game.nextQuestion()
        }
        revision += 1
        showStage(.emotion)
    }

    /// The right answer of the question now asked, with its feedback (or the closing message) on the screen.
    func qaFeedback() {
        guard let game = session else { return }
        qaHoldsCaption = true
        self.answer(game.question.answer)
    }

    /// The last question's right answer, its closing message on the cinema screen (without its feedback first).
    func qaClosing() {
        guard let game = session, let closing = game.film.closing else { return }
        qaQuestion(game.film.questions.count - 1)
        let asked = game.question
        guard (try? game.answer(asked.answer)) == true else { return }
        rightEmotion = asked.answer
        busy = true
        telling = true
        updateSpeaker()
        revision += 1
        qaHoldsCaption = true
        tell([closing]) { $0.showSuccess() }
    }

    func qaSuccess() {
        guard let game = session else { return }
        qaQuestion(game.film.questions.count - 1)
        _ = try? game.answer(game.question.answer)
        saveCompleted(game.film.id)
        showSuccess()
    }
}

/// The film on the cinema screen (Android VideoPlayer as CinemaFragment uses it): 20% volume, its last picture kept at
/// its end, paused while a long sentence is still being said.
@MainActor
final class CinemaFilmPlayer {
    let player = AVPlayer()
    var onEnded: (@MainActor () -> Void)?
    /// The film is at its start after `play(fromStart:)` (its seek is done): its position is this viewing's.
    private(set) var ready = false
    private var seeks = 0
    private var url: URL?
    private var endObserver: NSObjectProtocol?

    init() {
        player.volume = 0.2
        player.actionAtItemEnd = .pause
        player.preventsDisplaySleepDuringVideoPlayback = true
    }

    func load(_ url: URL) {
        guard url != self.url else { return }
        self.url = url
        let item = AVPlayerItem(url: url)
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime, object: item, queue: .main) { [weak self] _ in
            Task { @MainActor in self?.onEnded?() }
        }
        player.replaceCurrentItem(with: item)
    }

    func play(fromStart: Bool) {
        if fromStart {
            ready = false
            seeks += 1
            let seek = seeks
            player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero) { [weak self] _ in
                Task { @MainActor in
                    guard let self, seek == self.seeks else { return }
                    self.ready = true
                }
            }
        }
        player.play()
    }

    func pause() { player.pause() }

    func resume() { player.play() }

    var positionMs: Int {
        let seconds = player.currentTime().seconds
        return seconds.isFinite ? Int(seconds * 1000) : 0
    }

    /// The film's first picture, paused (the play button is over it).
    func showFirstFrame() {
        player.pause()
        seeks += 1
        ready = false
        player.seek(to: .zero, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    func stop() {
        player.pause()
        seeks += 1
        ready = false
        if url != nil { player.seek(to: .zero) }
    }

    func unload() {
        player.pause()
        if let endObserver { NotificationCenter.default.removeObserver(endObserver) }
        endObserver = nil
        player.replaceCurrentItem(with: nil)
        url = nil
    }
}
