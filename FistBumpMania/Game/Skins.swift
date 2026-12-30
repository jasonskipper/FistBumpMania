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

    /// Small decoration that trails behind the fist (image name).
    var trail: String? {
        switch self {
        case .classic: return nil
        case .ice: return "snowflake"
        case .golden: return "sparkle"
        case .robot: return "gear"
        case .flaming: return "flame"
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
