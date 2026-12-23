import XCTest
@testable import MinikPlus

/// Android CinemaGeometryTest (0791f93, 93e089f, 02e559c): the cinema's layout on phones and tablets (points, portrait,
/// the space under the status bar), with texts about as long as the longest the cinema shows (German, French).
final class CinemaGeometryTests: XCTestCase {
    private let screens: [(CGFloat, CGFloat)] = [
        (320, 568),   // a small phone
        (360, 640),
        (393, 713),   // the QA phone
        (412, 869),
        (617, 1025),  // the QA 7" tablet
        (800, 1232),  // a 10" tablet
        (1024, 1292)  // a 13" iPad
    ]

    private let textHeight: (CinemaText, CGFloat, CGFloat) -> CGFloat = { text, width, scale in
        let measure: (size: CGFloat, chars: CGFloat) = switch text {
        case .title: (23, 15)
        case .subtitle: (24, 18)
        case .name: (19, 25)
        case .orderHeading: (20, 46)
        case .question: (18, 66)
        case .wellDone: (28, 14)
        }
        let size = measure.size
        let chars = measure.chars
        let lines = max(1, (chars * 0.55 * size * scale / width).rounded(.up))
        return lines * 1.22 * size * scale
    }

    private func layout(_ w: CGFloat, _ h: CGFloat, rtl: Bool = false, pictures: Int = 5, options: Int = 3, films: Int = 1,
                        fewestOptions: Int? = nil) -> CinemaLayout {
        CinemaGeometry.layout(width: w, height: h, rtl: rtl, pictures: pictures, options: options, films: films,
                              fewestOptions: fewestOptions ?? options, textHeight: textHeight)
    }

    private func inside(_ b: CinemaBox, _ w: CGFloat, _ h: CGFloat) -> Bool {
        b.left >= -0.01 && b.top >= -0.01 && b.right <= w + 0.01 && b.bottom <= h + 0.01
    }

    func testTheFilmIsSixteenByNineAndNeverCropped() {
        for (w, h) in screens {
            for n in 3...5 {
                let l = layout(w, h, pictures: n)
                XCTAssertEqual(l.screen.width / l.screen.height, 16.0 / 9.0, accuracy: 0.001, "\(w) x \(h)")
                XCTAssertTrue(l.screenFrame.contains(l.screen))
                XCTAssertTrue(inside(l.screenFrame, w, h), "\(w) x \(h): the screen on the screen")
                XCTAssertGreaterThanOrEqual(l.screen.width, 0.6 * min(w - 28, 560), "\(w) x \(h): a big screen")
            }
        }
    }

    func testTheOrderingFitsWithoutOverlapsOnPhonesAndTablets() {
        for (w, h) in screens {
            for n in 3...5 {
                for rtl in [false, true] {
                    let l = layout(w, h, rtl: rtl, pictures: n)
                    let tag = "\(w) x \(h), \(n) pictures, rtl=\(rtl)"
                    let tray = CinemaBox(l.tray.map(\.left).min()!, l.tray.map(\.top).min()!, l.tray.map(\.right).max()!, l.tray.map(\.bottom).max()!)
                    let boxes = [l.screenFrame, l.watchAgain, l.orderPill, l.panel, tray]
                    for i in boxes.indices {
                        XCTAssertTrue(inside(boxes[i], w, h), "\(tag): box \(i) on the screen")
                        for j in (i + 1)..<boxes.count { XCTAssertFalse(boxes[i].overlaps(boxes[j]), "\(tag): \(i) and \(j) overlap") }
                    }
                    XCTAssertEqual(l.places.count, n)
                    XCTAssertEqual(l.tray.count, n)
                    for place in l.places { XCTAssertTrue(l.panel.contains(place), tag) }
                    for i in 0..<n {
                        for j in (i + 1)..<n {
                            XCTAssertFalse(l.places[i].overlaps(l.places[j]), "\(tag): places \(i), \(j)")
                            XCTAssertFalse(l.tray[i].overlaps(l.tray[j]), "\(tag): cards \(i), \(j)")
                        }
                    }
                    XCTAssertGreaterThanOrEqual(l.places[0].width, 52, tag)
                    XCTAssertGreaterThanOrEqual(l.tray[0].width, 60, tag)
                    XCTAssertEqual(l.tray[0].width / l.tray[0].height, CinemaGeometry.cardAspect, accuracy: 0.001)
                    XCTAssertEqual(l.places[0].width / l.places[0].height, CinemaGeometry.cardAspect, accuracy: 0.001)
                    for top in [l.logo, l.speaker, l.close, l.sign] { XCTAssertFalse(top.overlaps(l.screenFrame), tag) }
                    XCTAssertFalse(l.logo.overlaps(l.speaker) || l.speaker.overlaps(l.close), tag)
                }
            }
        }
    }

    func testPlacesRunRightToLeftInHebrewAndArabic() {
        for (w, h) in screens {
            for n in 3...5 {
                let ltr = layout(w, h, rtl: false, pictures: n)
                let rtl = layout(w, h, rtl: true, pictures: n)
                for i in 1..<n {
                    XCTAssertGreaterThan(ltr.places[i].left, ltr.places[i - 1].right)
                    XCTAssertLessThan(rtl.places[i].right, rtl.places[i - 1].left)
                }
                XCTAssertTrue(rtl.places[0].right > w / 2 && ltr.places[0].left < w / 2)
                for i in 0..<n {
                    XCTAssertEqual(w - ltr.places[i].right, rtl.places[i].left, accuracy: 0.01)
                    XCTAssertEqual(w - ltr.tray[i].right, rtl.tray[i].left, accuracy: 0.01)
                }
                XCTAssertTrue(rtl.logo.left > rtl.close.right && ltr.logo.right < ltr.close.left)
            }
        }
    }

    func testAThreePictureFilmLaysOutToo() {
        for (w, h) in screens {
            let l = layout(w, h, pictures: 3)
            XCTAssertEqual(l.places.count, 3)
            XCTAssertEqual(Set(l.tray.map(\.top)).count, 1)
            XCTAssertEqual((l.tray.map(\.left).min()! + l.tray.map(\.right).max()!) / 2, w / 2, accuracy: 0.5)
            XCTAssertEqual((l.places.map(\.left).min()! + l.places.map(\.right).max()!) / 2, w / 2, accuracy: 0.5)
            XCTAssertTrue(l.tray.allSatisfy { inside($0, w, h) })
        }
    }

    func testTheEmotionAnswersFitUnderTheQuestion() {
        for (w, h) in screens {
            for options in 2...4 {
                let l = layout(w, h, options: options)
                XCTAssertEqual(l.emotions.count, options)
                XCTAssertGreaterThanOrEqual(l.questionPill.top, l.watchAgain.bottom)
                XCTAssertTrue(l.questionPill.contains(l.question))
                for e in l.emotions {
                    XCTAssertTrue(inside(e, w, h), "\(w) x \(h)")
                    XCTAssertGreaterThanOrEqual(e.top, l.questionPill.bottom)
                    XCTAssertGreaterThanOrEqual(e.width, 60, "big enough to tap")
                }
                for i in 0..<options { for j in (i + 1)..<options { XCTAssertFalse(l.emotions[i].overlaps(l.emotions[j])) } }
            }
        }
    }

    func testTheFirstViewingSitsInTheMiddleAndStillFits() {
        for (w, h) in screens {
            for n in 3...5 {
                let l = layout(w, h, pictures: n)
                XCTAssertGreaterThanOrEqual(l.watchShift, 0)
                XCTAssertLessThanOrEqual(l.namePill.bottom + l.watchShift, l.seats.top + 0.01, "\(w) x \(h)")
                XCTAssertGreaterThanOrEqual(l.screenFrame.top + l.watchShift, l.sign.bottom - 0.01, "\(w) x \(h)")
                if l.watchShift > 0 {
                    let above = l.screenFrame.top + l.watchShift - (l.sign.bottom + 10 * l.scale)
                    let below = (l.seats.top - 12 * l.scale) - (l.namePill.bottom + l.watchShift)
                    XCTAssertEqual(above, below, accuracy: 1, "\(w) x \(h)")
                }
            }
        }
    }

    func testTheScreenStaysInPlaceFromTheFilmToTheQuestion() {
        let l = layout(393, 713)
        XCTAssertGreaterThanOrEqual(l.namePill.top, l.screenFrame.bottom)
        XCTAssertGreaterThanOrEqual(l.orderPill.top, l.watchAgain.bottom)
        XCTAssertGreaterThanOrEqual(l.watchAgain.top, l.screenFrame.bottom)
        XCTAssertEqual(l.watchAgain.centerX, 393 / 2, accuracy: 0.5)
    }

    func testPostersAreCentredAndScrollWhenThereAreMany() {
        for (w, h) in screens {
            let one = layout(w, h, films: 1)
            XCTAssertEqual(one.posters.count, 1)
            let p = one.posters[0]
            XCTAssertEqual(p.centerX, one.shelf.width / 2, accuracy: 0.5)
            XCTAssertTrue(p.bottom <= one.shelf.height + 0.01 && p.top >= 0, "one poster fits its window")
            XCTAssertEqual(p.height / p.width, CinemaGeometry.posterHeight, accuracy: 0.001)
            XCTAssertGreaterThanOrEqual(one.shelf.top, one.marquee.bottom)
            XCTAssertTrue(one.marquee.contains(one.subtitle))

            let many = layout(w, h, films: 9)
            XCTAssertEqual(many.posters.count, 9)
            for i in 0..<9 { for j in (i + 1)..<9 { XCTAssertFalse(many.posters[i].overlaps(many.posters[j])) } }
            XCTAssertTrue(many.posters.allSatisfy { $0.left >= 0 && $0.right <= many.shelf.width + 0.01 })
            XCTAssertGreaterThanOrEqual(many.postersHeight, many.posters.map(\.bottom).max()!, "the content is as tall as the posters")
            XCTAssertGreaterThanOrEqual(many.posters[0].width, 120, "\(w)")
        }
    }

    /// The cinema's four films: all in sight on the smallest phone and on tablets, two rows of two, never scrolling.
    func testTheFourFilmsAreAllInSight() {
        for (w, h) in screens {
            for rtl in [false, true] {
                let tag = "\(w) x \(h) rtl=\(rtl)"
                let l = layout(w, h, rtl: rtl, films: 4)
                XCTAssertEqual(l.posters.count, 4)
                XCTAssertEqual(l.postersHeight, l.shelf.height, accuracy: 0.01, "\(tag): nothing to scroll")
                for p in l.posters {
                    XCTAssertTrue(p.top >= 0 && p.bottom <= l.shelf.height + 0.01, tag)
                    XCTAssertTrue(p.left >= 0 && p.right <= l.shelf.width + 0.01, tag)
                    XCTAssertGreaterThanOrEqual(p.width, CinemaGeometry.minPosterWidth, "\(tag): a poster with a readable name")
                    XCTAssertEqual(p.height / p.width, CinemaGeometry.posterHeight, accuracy: 0.001)
                }
                for i in 0..<4 { for j in (i + 1)..<4 { XCTAssertFalse(l.posters[i].overlaps(l.posters[j]), tag) } }
                XCTAssertEqual(Set(l.posters.map(\.top)).count, 2, tag)
                XCTAssertEqual(Set(l.posters.map(\.left)).count, 2, tag)
                XCTAssertEqual(l.posters[0].top, l.posters[1].top, accuracy: 0.01)
                XCTAssertGreaterThan(l.posters[2].top, l.posters[0].bottom)
                if rtl { XCTAssertGreaterThan(l.posters[0].left, l.posters[1].right, tag) } else { XCTAssertLessThan(l.posters[0].right, l.posters[1].left, tag) }
                XCTAssertEqual((l.posters.map(\.left).min()! + l.posters.map(\.right).max()!) / 2, l.shelf.width / 2, accuracy: 0.5, tag)
                XCTAssertEqual((l.posters.map(\.top).min()! + l.posters.map(\.bottom).max()!) / 2, l.shelf.height / 2, accuracy: 0.5, tag)
                let one = layout(w, h, rtl: rtl, films: 1)
                XCTAssertEqual(one.screen.width, l.screen.width, accuracy: 0.01, tag)
                XCTAssertEqual(one.scale, l.scale, accuracy: 0.001, tag)
            }
        }
    }

    func testTwoOrThreeFilmsAreBigAndInSight() {
        for (w, h) in screens {
            for films in 2...3 {
                let l = layout(w, h, films: films)
                XCTAssertEqual(l.postersHeight, l.shelf.height, accuracy: 0.01)
                XCTAssertTrue(l.posters.allSatisfy { $0.width >= CinemaGeometry.minPosterWidth && $0.bottom <= l.shelf.height + 0.01 })
                for i in 0..<films { for j in (i + 1)..<films { XCTAssertFalse(l.posters[i].overlaps(l.posters[j])) } }
            }
        }
    }

    /// The film's questions keep one screen: the room is kept for the question with the fewest (tallest) cards.
    func testTheScreenStaysFromOneQuestionToTheNext() {
        for (w, h) in screens {
            let two = layout(w, h, options: 2, fewestOptions: 2)
            let three = layout(w, h, options: 3, fewestOptions: 2)
            let four = layout(w, h, options: 4, fewestOptions: 2)
            for l in [three, four] {
                XCTAssertEqual(two.screen, l.screen, "\(w) x \(h)")
                XCTAssertEqual(two.questionPill, l.questionPill, "\(w) x \(h)")
                XCTAssertTrue(l.emotions.allSatisfy { inside($0, w, h) && $0.top >= l.questionPill.bottom }, "\(w) x \(h)")
            }
            XCTAssertEqual(three.emotions.count, 3)
            XCTAssertEqual(four.emotions.count, 4)
        }
    }

    func testTheSuccessPanelIsOnTheScreen() {
        for (w, h) in screens {
            for rtl in [false, true] {
                let l = layout(w, h, rtl: rtl)
                let tag = "\(w) x \(h) rtl=\(rtl)"
                XCTAssertTrue(inside(l.successPanel, w, h), tag)
                for b in [l.successMinik, l.successTitle, l.playAgain, l.anotherFilm] { XCTAssertTrue(l.successPanel.contains(b), "\(tag) \(b)") }
                XCTAssertFalse(l.playAgain.overlaps(l.anotherFilm), tag)
                XCTAssertFalse(l.successMinik.overlaps(l.successTitle), tag)
                XCTAssertGreaterThanOrEqual(l.playAgain.height, 48, "\(tag): a big button")
            }
        }
    }
}
