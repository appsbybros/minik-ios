import XCTest
@testable import MinikPlus

/// The store's sounds and moving parts: Android RegisterChime's samples and View.wobble's angle.
final class ToyStoreEffectsTests: XCTestCase {
    func testTheChimeIsAndroidsSound() {
        let samples = ToyStoreChimeSound.samples()
        XCTAssertEqual(Int(0.09 * 22_050) + Int(0.32 * 22_050), samples.count)
        XCTAssertEqual(0, samples[0])
        XCTAssertLessThanOrEqual(samples.map { abs(Int($0)) }.max() ?? 0, Int(Double(Int16.max) * 0.33 * 1.35) + 1)
        // A WAV file: RIFF header and 16-bit samples.
        let wave = ToyStoreChimeSound.wave
        XCTAssertEqual(Data("RIFF".utf8), wave.prefix(4))
        XCTAssertEqual(44 + samples.count * 2, wave.count)
    }

    @MainActor
    func testTheWobbleEndsStraight() {
        XCTAssertEqual(0, ToyStoreWobble.angle(at: 0))
        XCTAssertEqual(0, ToyStoreWobble.angle(at: 1))
        XCTAssertGreaterThan(abs(ToyStoreWobble.angle(at: 0.1)), 1)
        for step in 0...100 {
            XCTAssertLessThanOrEqual(abs(ToyStoreWobble.angle(at: Double(step) / 100)), 7)
        }
    }
}
