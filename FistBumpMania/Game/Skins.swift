import UIKit

/// Looks for the player's fist. Cosmetic only: a skin never changes size, speed or grading.
enum Skin: String, CaseIterable, Codable {
    case classic, ice, golden, robot, flaming

    var title: String { rawValue.uppercased() }

    /// Coins. A decent run earns roughly 5-15.
    var price: Int {
        switch self {
        case .classic: return 0
        case .ice: return 30
        case .golden: return 75
        case .robot: return 125
        case .flaming: return 200
        }
    }

    /// Recolor applied to the fist art (nil = leave as is).
    var tint: UIColor? {
        switch self {
        case .classic: return nil
        case .ice: return UIColor(red: 0.35, green: 0.75, blue: 1, alpha: 1)
        case .golden: return UIColor(red: 1, green: 0.72, blue: 0.1, alpha: 1)
        case .robot: return UIColor(white: 0.6, alpha: 1)
        case .flaming: return UIColor(red: 1, green: 0.3, blue: 0.05, alpha: 1)
        }
    }

    /// How strongly the tint also darkens the fist (0...1); keeps bright art from going pastel.
    var depth: CGFloat {
        switch self {
        case .classic, .ice: return 0
        case .robot: return 0.4
        case .golden: return 0.7
        case .flaming: return 0.85
        }
    }

    /// Polished-metal shine.
    var isShiny: Bool { self == .golden || self == .robot }

    /// Small decoration that trails behind the fist.
    var trail: String? {
        switch self {
        case .classic: return nil
        case .ice: return "❄️"
        case .golden: return "✨"
        case .robot: return "⚙️"
        case .flaming: return "🔥"
        }
    }
}

/// Coins and owned skins. Coins only come from playing. Plain value type so it is easy to test.
struct Wallet: Codable, Equatable {
    private(set) var coins = 0
    private(set) var owned: Set<Skin> = [.classic]
    private(set) var selected: Skin = .classic

    /// Coins for a finished run: 1 per 100 points, and at least 1 if you scored at all.
    static func reward(score: Int) -> Int { score <= 0 ? 0 : max(1, score / 100) }

    mutating func earn(_ n: Int) { coins += max(0, n) }

    /// Buys and puts on a skin. Returns false (changing nothing) if it is owned or too expensive.
    mutating func buy(_ s: Skin) -> Bool {
        guard !owned.contains(s), coins >= s.price else { return false }
        coins -= s.price
        owned.insert(s)
        selected = s
        return true
    }

    mutating func select(_ s: Skin) -> Bool {
        guard owned.contains(s) else { return false }
        selected = s
        return true
    }
}
