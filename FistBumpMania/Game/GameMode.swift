import Foundation

enum GameMode: String, CaseIterable {
    case endless, boss, duel, daily

    var title: String {
        switch self {
        case .endless: return "ENDLESS RALLY"
        case .boss: return "BOSS BUMPS"
        case .duel: return "DUEL"
        case .daily: return "DAILY CHALLENGE"
        }
    }
    var subtitle: String {
        switch self {
        case .endless: return "Survive as long as you can"
        case .boss: return "Beat \(Campaign.bosses.count) bosses to win"
        case .duel: return "First to 3 round wins"
        case .daily: return "Same run for everyone, today only"
        }
    }
    /// Image name.
    var icon: String { "mode_\(rawValue)" }
    var theme: Art.Theme {
        switch self {
        case .endless: return .purple
        case .boss: return .boss
        case .duel: return .duel
        case .daily: return .daily
        }
    }
    var intro: String {
        let base = "Drag to line up with the red guide.\nRelease to punch, right as it launches!"
        switch self {
        case .endless: return base
        case .boss: return base + "\nPERFECT hits hurt bosses most."
        case .duel: return base + "\nPERFECT or GREAT wins the round."
        case .daily: return base + "\nOne seed per day."
        }
    }
}
