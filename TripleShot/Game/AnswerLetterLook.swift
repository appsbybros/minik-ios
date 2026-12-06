import Foundation

// Port of game/AnswerLetterLook.kt (Android 35474fa; new in 65d8661), statement by statement.
// Kotlin `object AnswerLetterLook` -> an enum with static members (`const val` -> `static let`). An ARGB colour Int is
// `Int` holding the Kotlin Int value (`0xCC0E1424.toInt()` is negative: `Int(Int32(bitPattern: ...))`, as APaint.color).
// Every function has the labelled form (the Kotlin parameter names) and the positional form.

/**
 * How the answer letters (A-D, א-ד) are drawn on the court in the shooting games: Shooting Challenge, practice and
 * live rooms (view/TripleShotGpuWorldView draws every answer marker with it).
 *
 * Owner (2026-12-05): "The options like א ב ג very hard to see in the picture, maybe I would make them a bit bit bigger,
 * also in the app. I played with the A B C and it was ok but still can be a bit bigger." Until then they were
 * [OLD_TEXT_DP] dp, white with a small soft shadow; now they are [GROWTH] times that, white with a thin dark outline so
 * they stay readable on bright courts too.
 *
 * Plain Kotlin, so the iOS app can copy it line by line.
 */
enum AnswerLetterLook {
    /** The letters' size before 2026-12-05, in dp (Android) / points (iOS). */
    static let OLD_TEXT_DP: Float = 14

    /** The letters' size now: 29 % bigger ("a bit bigger": about 25-30 %). */
    static let TEXT_DP: Float = 18

    /** The dark outline's stroke width, in dp; half of it shows around the white letter. */
    static let OUTLINE_DP: Float = 2.4

    /** The outline's colour, ARGB: a dark navy at 80 %, so the court still shows a little through it. */
    static let OUTLINE_ARGB: Int = Int(Int32(bitPattern: 0xCC0E1424))

    /** The letter's fill, ARGB: white. */
    static let FILL_ARGB: Int = Int(Int32(bitPattern: 0xFFFFFFFF))

    /** How much bigger the letters are than before. */
    static let GROWTH: Float = TEXT_DP / OLD_TEXT_DP

    /** The letter's text size in pixels for a screen with [density] pixels per dp. */
    static func textSizePx(density: Float) -> Float { return TEXT_DP * density }

    /** The outline's stroke width in pixels for a screen with [density] pixels per dp. */
    static func outlineWidthPx(density: Float) -> Float { return OUTLINE_DP * density }

    // Kotlin positional call forms.
    static func textSizePx(_ density: Float) -> Float { return textSizePx(density: density) }
    static func outlineWidthPx(_ density: Float) -> Float { return outlineWidthPx(density: density) }
}
