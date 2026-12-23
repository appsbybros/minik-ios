import AVFoundation
import SwiftUI

// The store's sounds and moving parts: Android RegisterChime, View.wobble, StarPillView's pop,
// ConfettiRectView and the decelerate interpolator, ported from Android 6052005.

/// Android DecelerateInterpolator() (1 - (1 - t)^2) is this cubic curve exactly.
enum ToyStoreMotion {
    static func decelerate(_ seconds: Double) -> Animation {
        .timingCurve(1.0 / 3.0, 2.0 / 3.0, 2.0 / 3.0, 1, duration: seconds)
    }

    /// Android OvershootInterpolator(tension).
    static func overshoot(_ t: Double, tension: Double = 3) -> Double {
        let u = t - 1
        return u * u * ((tension + 1) * u + tension) + 1
    }
}

/// A short cash-register "ka-ching", made in code (Android RegisterChime): 1318.5 Hz for 0.09 s,
/// then 1975.5 Hz for 0.32 s, each with a quick fade-in and a falling envelope.
@MainActor
final class ToyStoreChime {
    private var player: AVAudioPlayer?

    func play() {
        player?.stop()
        player = try? AVAudioPlayer(data: ToyStoreChimeSound.wave)
        player?.prepareToPlay()
        player?.play()
    }

    func stop() {
        player?.stop()
        player = nil
    }
}

enum ToyStoreChimeSound {
    static let rate = 22_050

    /// The chime's 16-bit samples, as Android writes them to its AudioTrack.
    static func samples() -> [Int16] {
        let notes: [(Double, Double)] = [(1318.5, 0.09), (1975.5, 0.32)]
        var samples: [Int16] = []
        for (frequency, seconds) in notes {
            let count = Int(seconds * Double(rate))
            for k in 0..<count {
                let t = Double(k) / Double(rate)
                let envelope = exp(-t * 9.0) * min(1.0, Double(k) / 60.0)
                let value = (sin(2 * Double.pi * frequency * t) + 0.35 * sin(2 * Double.pi * frequency * 2.01 * t)) * envelope
                samples.append(Int16(clamping: Int(value * 0.33 * Double(Int16.max))))
            }
        }
        return samples
    }

    /// The samples in a WAV file (PCM, 16 bit, mono), for AVAudioPlayer.
    static let wave: Data = {
        let pcm = samples()
        var data = Data()
        func append(_ text: String) { data.append(contentsOf: Array(text.utf8)) }
        func append32(_ value: UInt32) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        func append16(_ value: UInt16) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        let bytes = UInt32(pcm.count * 2)
        append("RIFF")
        append32(36 + bytes)
        append("WAVE")
        append("fmt ")
        append32(16)
        append16(1)
        append16(1)
        append32(UInt32(rate))
        append32(UInt32(rate * 2))
        append16(2)
        append16(16)
        append("data")
        append32(bytes)
        for sample in pcm {
            append16(UInt16(bitPattern: sample))
        }
        return data
    }()
}

/// Android View.wobble: a gentle 420 ms wobble, sin(4 pi d) * 7 degrees * (1 - d) with d decelerated.
/// `progress` counts wobbles: animating it by one (linearly, 0.42 s) plays one wobble; a whole
/// number is at rest.
struct ToyStoreWobble: GeometryEffect {
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    static let duration: Double = 0.42

    static func angle(at t: Double) -> Double {
        guard t > 0, t < 1 else { return 0 }
        let d = 1 - (1 - t) * (1 - t)
        return sin(d * 4 * Double.pi) * 7 * (1 - d)
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        let t = progress - progress.rounded(.down)
        let degrees = Self.angle(at: t)
        guard degrees != 0 else { return ProjectionTransform(CGAffineTransform.identity) }
        let radians = CGFloat(degrees * Double.pi / 180)
        let transform = CGAffineTransform(translationX: size.width / 2, y: size.height / 2)
            .rotated(by: radians)
            .translatedBy(x: -size.width / 2, y: -size.height / 2)
        return ProjectionTransform(transform)
    }
}

/// StarPillView: good rounds at this level, out of 3. A new star pops in (0.2 to 1, overshoot 3, 520 ms).
struct ToyStoreStarPill: View {
    let stars: Int
    let popIndex: Int?
    let popStart: Date?
    /// Hebrew and Arabic: the stars fill from the right (the store is laid out left to right, so this is explicit).
    var rtl = false

    static let popDuration: Double = 0.52

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: popStart == nil)) { timeline in
            Canvas { context, size in
                var scale: CGFloat = 1
                if let popStart {
                    let t = min(1, max(0, timeline.date.timeIntervalSince(popStart) / Self.popDuration))
                    scale = CGFloat(0.2 + 0.8 * ToyStoreMotion.overshoot(t))
                }
                ToyStorePainter.drawStarPill(context, size: size, stars: stars, popIndex: popStart == nil ? nil : popIndex, popScale: scale, rtl: rtl)
            }
        }
    }
}

/// Android ConfettiRectView.start(seconds): yellow and orange paper from the top, 120 pieces a
/// second for `seconds`, at most 240 at a time, each falling 2.8 to 4.2 s and fading out. The
/// motion is relative to the screen's height, as Android's pixels are on a phone about 2,000 px tall.
struct ToyStoreConfettiView: View {
    let startedAt: Date
    let seconds: Double
    @Environment(\.scenePhase) private var scenePhase
    @State private var pieces: [ToyStoreConfettiPiece] = []

    /// When the last piece is gone.
    static func lifetime(seconds: Double) -> Double { seconds + 4.3 }

    private static let palette: [Color] = [
        ToyStoreColors.hex(0xFFC107), ToyStoreColors.hex(0xFFA000), ToyStoreColors.hex(0xFFB74D),
        ToyStoreColors.hex(0xFF9800), ToyStoreColors.hex(0xFF7043), ToyStoreColors.hex(0xFFE082)
    ]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: scenePhase != .active)) { timeline in
            Canvas { context, size in
                Self.draw(pieces, in: context, size: size, elapsed: timeline.date.timeIntervalSince(startedAt))
            }
        }
        .onAppear {
            pieces = ToyStoreConfettiPiece.make(seconds: seconds, seed: UInt64.random(in: 1...UInt64.max))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private static func draw(_ pieces: [ToyStoreConfettiPiece], in context: GraphicsContext, size: CGSize, elapsed: Double) {
        let width = Double(size.width)
        let height = max(1, Double(size.height))
        let gravity = 0.44 * height
        for piece in pieces {
            let age = elapsed - piece.born
            guard age >= 0, age <= piece.ends else { continue }
            let x = width * piece.startX + piece.vx * width * age
            let y = -height * 0.15 * piece.startY + piece.vy * height * age + 0.5 * gravity * age * age
            let depth = 0.6 + 0.7 * min(1, max(0, y / height))
            let w = piece.base * depth
            let h = piece.base * piece.stretch * depth
            if y - h > height { continue }
            let t = age / piece.lifetime
            var particle = context
            particle.opacity = max(0, min(1, 1 - t * t))
            particle.translateBy(x: CGFloat(x), y: CGFloat(y))
            particle.rotate(by: .degrees(piece.rotation + piece.spin * age))
            let rect = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
            particle.fill(ToyStorePainter.roundRect(rect, 2), with: .color(palette[piece.color % palette.count]))
        }
    }
}

struct ToyStoreConfettiPiece: Hashable {
    /// Seconds after the start when the piece appears, and how long it lives (to its fade or its fall off the screen).
    let born: Double
    let lifetime: Double
    let ends: Double
    let startX: Double
    let startY: Double
    /// Speeds as parts of the screen's width and height per second.
    let vx: Double
    let vy: Double
    let base: Double
    let stretch: Double
    let rotation: Double
    let spin: Double
    let color: Int

    static func make(seconds: Double, seed: UInt64) -> [ToyStoreConfettiPiece] {
        var random = ToyStoreSeededRandom(seed: seed)
        func unit() -> Double { Double.random(in: 0..<1, using: &random) }
        let emitted = Int(120 * seconds)
        var pieces: [ToyStoreConfettiPiece] = []
        for index in 0..<max(1, emitted) {
            let born = Double(index) / 120
            // At most 240 pieces at a time.
            let alive = pieces.filter { born - $0.born < $0.ends }.count
            let lifetime = 2.8 + 1.4 * unit()
            let startX = unit()
            let startY = unit()
            let vx = (unit() - 0.5) * 0.11
            let vy = 0.045 + 0.06 * unit()
            let base = 3 + 4 * unit()
            let long = unit() < 0.35
            let stretch = long ? 1.8 + 1.4 * unit() : 0.9 + 0.7 * unit()
            let rotation = 360 * unit()
            let spin = (unit() - 0.5) * 540
            let color = Int(unit() * 6)
            guard alive < 240 else { continue }
            // It leaves the screen when it has fallen 1 + 0.15 * startY heights (0.44 heights per second squared).
            let g = 0.44
            let drop = 1 + 0.15 * startY
            let fall = (-vy + (vy * vy + 2 * g * drop).squareRoot()) / g
            pieces.append(ToyStoreConfettiPiece(
                born: born, lifetime: lifetime, ends: min(lifetime, fall + 0.1),
                startX: startX, startY: startY, vx: vx, vy: vy, base: base, stretch: stretch,
                rotation: rotation, spin: spin, color: color
            ))
        }
        return pieces
    }
}

/// The speaker button of the store's top bar (bg_pretty_speaker: #F4F1FF with a 2 dp #9D86F5
/// ring, the speaker tinted #3F4FAD with a fifth of the button's width around it).
struct ToyStoreSpeakerFace: View {
    let diameter: CGFloat

    var body: some View {
        Image(systemName: "speaker.wave.2.fill")
            .resizable()
            .scaledToFit()
            .foregroundStyle(ToyStoreColors.hex(0x3F4FAD))
            .frame(width: diameter * 0.6, height: diameter * 0.6)
            .environment(\.layoutDirection, .leftToRight)
            .frame(width: diameter, height: diameter)
            .background(Circle().fill(LanguageSkyPalette.speakerFill))
            .overlay(Circle().strokeBorder(LanguageSkyPalette.speakerRing, lineWidth: 2))
    }
}

/// GreenButtonView: the green Done / Pay button, with the press lift.
struct ToyStoreGreenButtonStyle: ButtonStyle {
    let label: String

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return Canvas { context, size in
            ToyStorePainter.drawGreenButton(context, size: size, label: label, pressed: pressed)
        }
        .contentShape(Capsule())
    }
}

/// CoinView: a gold coin button; the face is darker while it is pressed.
struct ToyStoreCoinButtonStyle: ButtonStyle {
    let value: Int

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return Canvas { context, size in
            ToyStorePainter.drawCoin(context, CGRect(origin: .zero, size: size), value: String(value), pressed: pressed)
        }
        .contentShape(Circle())
    }
}
