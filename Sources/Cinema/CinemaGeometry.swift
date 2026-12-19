import CoreGraphics
import Foundation

// Android cinema/CinemaGeometry.kt (0791f93, 93e089f; Android main f322517), the same numbers in points (Android dp).
// Unit tested (CinemaGeometryTests.swift, Android CinemaGeometryTest).

/// The Toy Store's box (Android letterbridge Box): a rectangle in points.
typealias CinemaBox = ToyStoreBox

/// The texts the screen measures for the layout (its real labels, with the device's text size).
enum CinemaText: CaseIterable, Hashable, Sendable {
    case title, subtitle, name, orderHeading, question, wellDone
}

/// Where everything of Minik's Cinema goes, in points, for a portrait screen of any size. The top bar (logo,
/// speaker, close) and the title sign are on every screen. Below them:
/// - SELECT: the "Choose a film" marquee and the posters, all in sight when they fit at a readable size (four
///   films: two rows of two), scrolling up and down when there are more;
/// - WATCH, ORDER, EMOTION: the cinema screen (16:9, the same place in all three), then "Watch again", the heading
///   pill and the places with the tray of story pictures, or the emotion question's answers;
/// - SUCCESS: a panel over the cinema with Minik, "Well done!" and two buttons.
/// Places and tray run right to left in right-to-left languages (place 1 at the right), left to right otherwise.
struct CinemaLayout: Hashable {
    let scale: CGFloat
    let width: CGFloat
    let height: CGFloat
    let rtl: Bool
    let logo: CinemaBox
    let speaker: CinemaBox
    let close: CinemaBox
    let sign: CinemaBox
    let title: CinemaBox
    // SELECT
    let marquee: CinemaBox
    let subtitle: CinemaBox
    /// The posters' window (it scrolls), and each poster's box inside its scrolling content (0 = the window's top).
    let shelf: CinemaBox
    let posters: [CinemaBox]
    let postersHeight: CGFloat
    // The film
    let screenFrame: CinemaBox
    /// The film itself: exactly 16:9, inside the frame.
    let screen: CinemaBox
    let watchAgain: CinemaBox
    /// WATCH: the film's name under the screen.
    let namePill: CinemaBox
    let name: CinemaBox
    // ORDER
    let orderPill: CinemaBox
    let orderHeading: CinemaBox
    let panel: CinemaBox
    /// Place 1, 2, 3... (in reading order on the screen).
    let places: [CinemaBox]
    /// The story pictures' homes on the tray, by tray position (reading order).
    let tray: [CinemaBox]
    // EMOTION
    let questionPill: CinemaBox
    let question: CinemaBox
    let emotions: [CinemaBox]
    /// The cinema seats at the bottom (decoration).
    let seats: CinemaBox
    // SUCCESS
    let successPanel: CinemaBox
    let successMinik: CinemaBox
    let successTitle: CinemaBox
    let playAgain: CinemaBox
    let anotherFilm: CinemaBox
    /// WATCH: how far (points) the screen and the film's name sit lower than `screenFrame` during the first viewing,
    /// in the middle of the room between the title sign and the seats; they slide up to `screenFrame` for the activity.
    var watchShift: CGFloat = 0
}

enum CinemaGeometry {
    /// Story picture cards: width / height. The pictures are 16:9; a card shows their middle 3/4 (4:3).
    static let cardAspect: CGFloat = 4.0 / 3.0
    /// The film: width / height.
    static let filmAspect: CGFloat = 16.0 / 9.0
    /// Emotion pictures: width / height (the bank's pictures are 3:4).
    static let emotionAspect: CGFloat = 3.0 / 4.0
    /// A poster: its picture is square, its name under it; height / width of the whole poster.
    static let posterHeight: CGFloat = 1.32
    /// Minik's success picture (minik_plus_success2): width / height.
    static let successMinikAspect: CGFloat = 969.0 / 1244.0
    /// The smallest poster width (points) that still shows the poster's name: below it the posters scroll.
    static let minPosterWidth: CGFloat = 120

    /// `options`: the answers of the question now asked (their cards); `fewestOptions`: the fewest answers of the
    /// film's questions, so the screen keeps its size from one question to the next (fewer answers, taller cards).
    /// `textHeight(text, width, scale)` measures a text as the screen draws it.
    static func layout(
        width: CGFloat,
        height: CGFloat,
        rtl: Bool,
        pictures: Int,
        options: Int,
        films: Int,
        fewestOptions: Int? = nil,
        textHeight: (CinemaText, CGFloat, CGFloat) -> CGFloat
    ) -> CinemaLayout {
        let base = min(max(min(width / 393, height / 713), 0.72), 1.8)
        var best: CinemaLayout?
        // Android steps a Float from 1 down by 0.05 while it is at least 0.55 (10 sizes).
        var factor: Float = 1
        let roomOptions = max(min(fewestOptions ?? options, options), 1)
        while factor >= 0.55 {
            for twoRows in (pictures >= 4 ? [true, false] : [false]) {
                let (layout, fits) = attempt(
                    w: width, h: height, rtl: rtl, s: base * CGFloat(factor), n: pictures, options: options,
                    roomOptions: roomOptions, films: films, twoRows: twoRows, textHeight: textHeight
                )
                if best == nil { best = layout }
                if fits { return layout }
            }
            factor -= 0.05
        }
        return best!
    }

    private static func attempt(
        w: CGFloat, h: CGFloat, rtl: Bool, s: CGFloat, n: Int, options: Int, roomOptions: Int, films: Int, twoRows: Bool,
        textHeight: (CinemaText, CGFloat, CGFloat) -> CGFloat
    ) -> (CinemaLayout, Bool) {
        let margin = min(14 * s, 26)
        let contentW = w - 2 * margin
        func mirror(_ b: CinemaBox) -> CinemaBox { rtl ? CinemaBox(w - b.right, b.top, w - b.left, b.bottom) : b }

        // Top bar (as in the other Plus games): logo at the start, the speaker in the middle, close at the end.
        let barTop = 6 * s
        let logoH = 54 * s
        let logoW = logoH * 1.08
        let closeSize = 40 * s
        let speakerSize = 52 * s
        let barH = max(logoH, speakerSize)
        let logo = mirror(.of(margin, barTop, logoW, logoH))
        let close = mirror(.of(w - margin - closeSize, barTop + (barH - closeSize) / 2, closeSize, closeSize))
        let speaker = CinemaBox.of((w - speakerSize) / 2, barTop + (barH - speakerSize) / 2, speakerSize, speakerSize)

        // The title sign: "Minik's Cinema", with a star at each end.
        let signW = min(contentW - 16 * s, 340 * s)
        let signPadX = 34 * s
        let signPadY = 9 * s
        let titleW = signW - 2 * signPadX
        let titleH = textHeight(.title, titleW, s)
        let sign = CinemaBox.of((w - signW) / 2, barTop + barH + 4 * s, signW, titleH + 2 * signPadY)
        let title = CinemaBox.of(sign.left + signPadX, sign.top + signPadY, titleW, titleH)

        // The seats: a row at the bottom of every screen.
        let seatsH = min(64 * s, 0.09 * h)

        // ---- SELECT: the marquee and the posters ----
        let marqueeW = min(contentW - 40 * s, 290 * s)
        let marqueePadX = 30 * s
        let marqueePadY = 12 * s
        let subtitleW = marqueeW - 2 * marqueePadX
        let subtitleH = textHeight(.subtitle, subtitleW, s)
        let marquee = CinemaBox.of((w - marqueeW) / 2, sign.bottom + 12 * s, marqueeW, subtitleH + 2 * marqueePadY)
        let subtitle = CinemaBox.of(marquee.left + marqueePadX, marquee.top + marqueePadY, subtitleW, subtitleH)
        let shelf = CinemaBox(margin, marquee.bottom + 12 * s, w - margin, h - seatsH - 4 * s)
        let posterGap = 14 * s
        let posterPad = 8 * s
        let maxPosterW = 260 * s
        func byWidth(_ columns: Int) -> CGFloat {
            (shelf.width - 2 * posterPad - CGFloat(columns - 1) * posterGap) / CGFloat(columns)
        }
        /// The biggest poster with `columns` columns when every row fits in the window (no scrolling).
        func fitting(_ columns: Int) -> CGFloat {
            let rows = (films + columns - 1) / columns
            return min(byWidth(columns), (shelf.height - 2 * posterPad - CGFloat(rows - 1) * posterGap) / CGFloat(rows) / posterHeight, maxPosterW)
        }
        // Several films: the columns that give the biggest posters with all of them in sight (four films: two rows of
        // two on phones and tablets); when that makes them too small, two or three columns that scroll.
        var inSight: Int?
        if films > 1 {
            // Kotlin maxByOrNull keeps the first of equal values.
            var bestColumns = 1
            for columns in 1...min(films, 4) where fitting(columns) > fitting(bestColumns) { bestColumns = columns }
            if fitting(bestColumns) >= minPosterWidth { inSight = bestColumns }
        }
        let columns: Int
        if films <= 1 {
            columns = 1
        } else if let inSight {
            columns = inSight
        } else {
            columns = w >= 560 ? 3 : 2
        }
        let posterW: CGFloat
        if films <= 1 {
            posterW = min(min(0.66 * contentW, 300 * s), (shelf.height - 2 * posterPad) / posterHeight)
        } else if inSight != nil {
            posterW = fitting(columns)
        } else {
            posterW = min(byWidth(columns), maxPosterW)
        }
        let posterH = posterW * posterHeight
        let rows = films <= 0 ? 0 : (films + columns - 1) / columns
        let gridW = CGFloat(columns) * posterW + CGFloat(columns - 1) * posterGap
        let gridLeft = (shelf.width - gridW) / 2
        let gridH = CGFloat(rows) * posterH + CGFloat(max(0, rows - 1)) * posterGap
        // Posters that all fit sit in the middle of the window; more rows start at its top and scroll.
        let gridTop = max(posterPad, (shelf.height - gridH) / 2)
        let posters: [CinemaBox] = (0..<max(films, 0)).map { i in
            let row = i / columns
            let col = i % columns
            // A last row that is not full is centred, as the single film is.
            let inRow = min(columns, films - row * columns)
            let rowLeft = gridLeft + (gridW - (CGFloat(inRow) * posterW + CGFloat(inRow - 1) * posterGap)) / 2
            let left = rowLeft + CGFloat(col) * (posterW + posterGap)
            let box = CinemaBox.of(left, gridTop + CGFloat(row) * (posterH + posterGap), posterW, posterH)
            return rtl ? CinemaBox(shelf.width - box.right, box.top, shelf.width - box.left, box.bottom) : box
        }
        let postersHeight = max(shelf.height, gridTop + gridH + posterPad)

        // ---- The film's screens: what goes under the cinema screen ----
        let gap = 8 * s
        let buttonH = 42 * s
        let pillPadX = 18 * s
        let pillPadY = 8 * s
        let pillW = min(contentW - 8 * s, 380 * s)
        let pillTextW = pillW - 2 * pillPadX
        let orderTextH = textHeight(.orderHeading, pillTextW, s)
        let questionTextH = textHeight(.question, pillTextW, s)
        let nameTextH = textHeight(.name, pillTextW, s)

        // The places: one row of n, in a light panel.
        let panelPad = 8 * s
        let placeGap = 7 * s
        let placeW = min((contentW - 2 * panelPad - CGFloat(n - 1) * placeGap) / CGFloat(n), 150 * s)
        let placeH = placeW / cardAspect
        let panelH = placeH + 2 * panelPad
        // The tray: one row, or two (3 + 2, 2 + 2) with bigger pictures.
        let perRow = twoRows ? Int((Double(n) / 2).rounded(.up)) : n
        let trayRows = twoRows ? 2 : 1
        let trayGap = 10 * s
        let cardW = min((contentW - CGFloat(perRow - 1) * trayGap) / CGFloat(perRow), 175 * s)
        let cardH = cardW / cardAspect
        let trayH = CGFloat(trayRows) * cardH + CGFloat(trayRows - 1) * trayGap
        let orderNeeds = gap + buttonH + gap + (orderTextH + 2 * pillPadY) + 10 * s + panelH + 12 * s + trayH
        // The emotion answers: one row of cards, each the picture and its name. The room is kept for the film's
        // question with the fewest answers (the tallest cards), so the screen does not move between its questions.
        let emotionGap = 12 * s
        let emotionLabelH = 34 * s
        func emotionWidth(_ count: Int) -> CGFloat {
            min((contentW - CGFloat(count - 1) * emotionGap) / CGFloat(count), 160 * s)
        }
        let emotionW = emotionWidth(options)
        let emotionH = emotionW / emotionAspect + emotionLabelH
        let emotionNeeds = gap + buttonH + gap + (questionTextH + 2 * pillPadY) + 14 * s +
            max(emotionH, emotionWidth(roomOptions) / emotionAspect + emotionLabelH)
        let belowNeeds = max(orderNeeds, emotionNeeds) + 6 * s + min(seatsH, 30 * s)

        // The screen: as big as the width allows, and as the room above the activity allows.
        let bezel = 9 * s
        let frameTop = sign.bottom + 10 * s
        let maxFrameH = h - frameTop - belowNeeds
        let frameW = min(min(contentW, (maxFrameH - 2 * bezel) * filmAspect + 2 * bezel), 720 * s)
        let screenW = frameW - 2 * bezel
        let screenH = screenW / filmAspect
        let screenFrame = CinemaBox.of((w - frameW) / 2, frameTop, frameW, screenH + 2 * bezel)
        let screen = CinemaBox.of(screenFrame.left + bezel, screenFrame.top + bezel, screenW, screenH)

        let watchW = min(contentW * 0.62, 230 * s)
        let watchAgain = CinemaBox.of((w - watchW) / 2, screenFrame.bottom + gap, watchW, buttonH)
        let nameW = min(pillW, max(watchW, 0.8 * contentW))
        let namePill = CinemaBox.of((w - nameW) / 2, screenFrame.bottom + 14 * s, nameW, nameTextH + 2 * pillPadY)
        let name = CinemaBox.of(namePill.left + pillPadX, namePill.top + pillPadY, nameW - 2 * pillPadX, nameTextH)

        let orderPill = CinemaBox.of((w - pillW) / 2, watchAgain.bottom + gap, pillW, orderTextH + 2 * pillPadY)
        let orderHeading = CinemaBox.of(orderPill.left + pillPadX, orderPill.top + pillPadY, pillTextW, orderTextH)
        let placesW = CGFloat(n) * placeW + CGFloat(n - 1) * placeGap
        let panel = CinemaBox.of((w - placesW) / 2 - panelPad, orderPill.bottom + 10 * s, placesW + 2 * panelPad, panelH)
        let places: [CinemaBox] = (0..<n).map { i in
            mirror(.of(panel.left + panelPad + CGFloat(i) * (placeW + placeGap), panel.top + panelPad, placeW, placeH))
        }
        let trayTop = panel.bottom + 12 * s
        let tray: [CinemaBox] = (0..<n).map { i in
            let row = i / perRow
            let inRow = min(perRow, n - row * perRow)
            let rowW = CGFloat(inRow) * cardW + CGFloat(inRow - 1) * trayGap
            let col = i % perRow
            return mirror(.of((w - rowW) / 2 + CGFloat(col) * (cardW + trayGap), trayTop + CGFloat(row) * (cardH + trayGap), cardW, cardH))
        }

        let questionPill = CinemaBox.of((w - pillW) / 2, watchAgain.bottom + gap, pillW, questionTextH + 2 * pillPadY)
        let question = CinemaBox.of(questionPill.left + pillPadX, questionPill.top + pillPadY, pillTextW, questionTextH)
        let emotionsW = CGFloat(options) * emotionW + CGFloat(options - 1) * emotionGap
        let emotions: [CinemaBox] = (0..<options).map { i in
            mirror(.of((w - emotionsW) / 2 + CGFloat(i) * (emotionW + emotionGap), questionPill.bottom + 14 * s, emotionW, emotionH))
        }

        let lowest = max(tray.map(\.bottom).max() ?? 0, emotions.map(\.bottom).max() ?? 0)
        let seatsTop = max(lowest + 6 * s, h - seatsH)
        let seats = CinemaBox(0, seatsTop, w, max(h, seatsTop + 1))

        // ---- SUCCESS: a panel in the middle ----
        let successW = min(contentW - 12 * s, 340 * s)
        let successPad = 18 * s
        let innerW = successW - 2 * successPad
        let wellDoneH = textHeight(.wellDone, innerW, s)
        let minikH = min(170 * s, 0.26 * h)
        // The two buttons are never smaller than a child's tap (48 points), even on the smallest phone.
        let successButtonH = max(48, 52 * s)
        let successH = successPad + minikH + 10 * s + wellDoneH + 18 * s + successButtonH + 12 * s + successButtonH + successPad
        let successPanel = CinemaBox.of((w - successW) / 2, max(sign.bottom + 8 * s, (h - successH) / 2), successW, successH)
        let minikW = minikH * successMinikAspect
        let successMinik = CinemaBox.of((w - minikW) / 2, successPanel.top + successPad, minikW, minikH)
        let successTitle = CinemaBox.of(successPanel.left + successPad, successMinik.bottom + 10 * s, innerW, wellDoneH)
        let playAgain = CinemaBox.of(successPanel.left + successPad, successTitle.bottom + 18 * s, innerW, successButtonH)
        let anotherFilm = CinemaBox.of(successPanel.left + successPad, playAgain.bottom + 12 * s, innerW, successButtonH)

        let groupH = namePill.bottom - screenFrame.top
        let roomBottom = seats.top - 12 * s
        let watchShift = max(0, frameTop + (roomBottom - frameTop - groupH) / 2 - screenFrame.top)

        let layout = CinemaLayout(
            scale: s, width: w, height: h, rtl: rtl, logo: logo, speaker: speaker, close: close, sign: sign, title: title,
            marquee: marquee, subtitle: subtitle, shelf: shelf, posters: posters, postersHeight: postersHeight,
            screenFrame: screenFrame, screen: screen, watchAgain: watchAgain, namePill: namePill, name: name,
            orderPill: orderPill, orderHeading: orderHeading, panel: panel, places: places, tray: tray,
            questionPill: questionPill, question: question, emotions: emotions, seats: seats,
            successPanel: successPanel, successMinik: successMinik, successTitle: successTitle,
            playAgain: playAgain, anotherFilm: anotherFilm, watchShift: watchShift
        )
        let fits = frameW >= 0.72 * min(contentW, 560 * s) &&
            lowest <= h - 4 * s &&
            placeW >= 52 && cardW >= 60 &&
            successPanel.bottom <= h &&
            (films <= 1 || posterW >= minPosterWidth)
        return (layout, fits)
    }
}
