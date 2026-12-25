import UIKit

/// Result quality of a bump. Ordered so `min(a, b)` gives the worse one.
enum Grade: Int, Comparable {
    case weak = 0, good, great, perfect

    static func < (a: Grade, b: Grade) -> Bool { a.rawValue < b.rawValue }

    var title: String {
        switch self {
        case .perfect: return "PERFECT!"
        case .great: return "GREAT!"
        case .good: return "GOOD"
        case .weak: return "WEAK"
        }
    }

    var points: Int {
        switch self {
        case .perfect: return 100
        case .great: return 50
        case .good: return 25
        case .weak: return 5
        }
    }

    /// Damage dealt to a boss.
    var bossDamage: Int {
        switch self {
        case .perfect: return 2
        case .great, .good: return 1
        case .weak: return 0
        }
    }

    /// Gold, blue, white, gray: also distinct in brightness, and no red/green pair,
    /// so they stay apart for colorblind players.
    var color: UIColor {
        switch self {
        case .perfect: return UIColor(red: 1.0, green: 0.84, blue: 0.2, alpha: 1)
        case .great: return UIColor(red: 0.3, green: 0.72, blue: 1.0, alpha: 1)
        case .good: return UIColor(white: 0.95, alpha: 1)
        case .weak: return UIColor(white: 0.62, alpha: 1)
        }
    }
}

/// Pure grading rules (unit-tested).
enum Grading {
    /// Timing error windows in seconds: perfect, great, good.
    static let timingWindows: [CGFloat] = [0.045, 0.10, 0.18]
    /// Vertical alignment windows in fist-heights: perfect, great, good.
    static let alignWindows: [CGFloat] = [0.12, 0.30, 0.55]

    static func timingGrade(error: CGFloat, scale: CGFloat = 1) -> Grade {
        grade(for: abs(error), windows: timingWindows, scale: scale)
    }

    static func alignmentGrade(offset: CGFloat, scale: CGFloat = 1) -> Grade {
        grade(for: abs(offset), windows: alignWindows, scale: scale)
    }

    static func multiplier(combo: Int) -> Int { 1 + max(combo, 0) / 3 }

    private static func grade(for v: CGFloat, windows: [CGFloat], scale: CGFloat) -> Grade {
        if v < windows[0] * scale { return .perfect }
        if v < windows[1] * scale { return .great }
        if v < windows[2] * scale { return .good }
        return .weak
    }
}
