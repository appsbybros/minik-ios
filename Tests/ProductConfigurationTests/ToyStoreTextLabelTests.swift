import SwiftUI
import UIKit
import XCTest
@testable import MinikPlus

/// UI rule 1 for the texts drawn by ToyStoreTextLabel (Toy Store, Magic Lab, the catch games, Big · Small · Equal):
/// the ink offset really moves the text on screen. It used to be the label's own transform, which SwiftUI cancelled
/// by setting the label's frame, so every Hebrew title stayed 5.5 px low.
final class ToyStoreTextLabelTests: XCTestCase {
    @MainActor
    func testTheOffsetSurvivesTheFrameBeingSetAgain() {
        let host = ToyStoreTextHost()
        host.offsetY = -3.5
        host.frame = CGRect(x: 10, y: 20, width: 200, height: 40)
        host.layoutIfNeeded()
        XCTAssertEqual(host.label.frame, CGRect(x: 0, y: -3.5, width: 200, height: 40))

        host.frame = CGRect(x: 12, y: 30, width: 180, height: 44)
        host.layoutIfNeeded()
        XCTAssertEqual(host.label.frame, CGRect(x: 0, y: -3.5, width: 180, height: 44))

        host.offsetY = 2
        host.layoutIfNeeded()
        XCTAssertEqual(host.label.frame.minY, 2)
    }

    @MainActor
    func testSwiftUIDrawsTheTextAtItsOffset() throws {
        let text = ToyStoreStyledText(attributed: NSAttributedString(
            string: "חנות הצעצועים",
            attributes: [.font: UIFont.systemFont(ofSize: 30, weight: .bold)]))
        for offset: CGFloat in [-4, 0, 3] {
            let hosting = UIHostingController(rootView:
                ToyStoreTextLabel(text: text, width: 220, height: 50, offsetY: offset)
                    .frame(width: 220, height: 50)
                    .position(x: 150, y: 100))
            let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300))
            window.rootViewController = hosting
            window.isHidden = false
            hosting.view.setNeedsLayout()
            hosting.view.layoutIfNeeded()

            let host = try XCTUnwrap(Self.find(ToyStoreTextHost.self, in: hosting.view))
            host.layoutIfNeeded()
            let box = host.convert(host.bounds, to: window)
            let drawn = host.label.convert(host.label.bounds, to: window)
            XCTAssertEqual(box.height, 50, accuracy: 0.01)
            XCTAssertEqual(drawn.minY - box.minY, offset, accuracy: 0.01, "offset \(offset)")
            XCTAssertEqual(drawn.height, box.height, accuracy: 0.01)
            window.isHidden = true
        }
    }

    @MainActor
    private static func find<T: UIView>(_ type: T.Type, in view: UIView) -> T? {
        if let match = view as? T { return match }
        for child in view.subviews {
            if let match = find(type, in: child) { return match }
        }
        return nil
    }
}
