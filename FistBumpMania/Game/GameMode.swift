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
        case .boss: return "Beat 5 bosses to win"
        case .duel: return "First to 3 round wins"
        case .daily: return "Same run for everyone, today only"
        }
    }
    var emoji: String {
        switch self {
        case .endless: return "♾️"
        case .boss: return "👑"
        case .duel: return "⚔️"
        case .daily: return "📅"
        }
    }
    var intro: String {
        let base = "Drag to line up with the red guide.\nRelease to punch — right as it launches!"
        switch self {
        case .endless: return base
        case .boss: return base + "\nPERFECT hits hurt bosses most."
        case .duel: return base + "\nPERFECT or GREAT wins the round."
        case .daily: return base + "\nOne seed per day."
        }
    }
}

struct Boss {
    let name: String
    let profile: BotProfile
    let hp: Int
}

enum Campaign {
    static let bosses: [Boss] = [
        Boss(name: "ROOKIE ROY", profile: .rookie, hp: 5),
        Boss(name: "TRICKY TINA", profile: .trickster, hp: 7),
        Boss(name: "SPEEDY SAM", profile: .speedster, hp: 8),
        Boss(name: "BIG BRUNO", profile: .bruiser, hp: 10),
        Boss(name: "NINJA NIKO", profile: .ninja, hp: 12),
    ]
}
