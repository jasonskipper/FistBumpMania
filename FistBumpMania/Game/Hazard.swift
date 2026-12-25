import UIKit

/// A twist on one round. At most one per round, picked from the round's plan.
enum Hazard: String, CaseIterable {
    case spike   // hurts to bump: dodge it
    case wind    // pushes your fist up or down while you aim
    case ice     // bump it and your aim is sluggish next round, unless it's PERFECT
    case decoy   // two fists wind up, the fake fades before the punch

    /// Staying off its line without punching counts as a dodge.
    var isDodgeable: Bool { self == .spike || self == .ice }

    var tag: String {
        switch self {
        case .spike: return "⚠️ SPIKED"
        case .wind: return "💨 WIND"
        case .ice: return "❄️ ICY"
        case .decoy: return "?"
        }
    }

    /// Fist color, or nil to keep the bot's own.
    var tint: UIColor? {
        switch self {
        case .spike: return UIColor(red: 0.6, green: 0.1, blue: 0.9, alpha: 1)
        case .ice: return UIColor(red: 0.3, green: 0.8, blue: 1, alpha: 1)
        case .wind, .decoy: return nil
        }
    }

    /// Guide line and tag color.
    var lineColor: UIColor? {
        switch self {
        case .spike: return UIColor(red: 0.8, green: 0.4, blue: 1, alpha: 1)
        case .ice: return UIColor(red: 0.5, green: 0.9, blue: 1, alpha: 1)
        case .wind, .decoy: return nil
        }
    }

    /// Shown once, before the first round that has it.
    var tip: (title: String, text: String) {
        switch self {
        case .spike: return ("⚠️ SPIKED FIST", "Don't bump it!\nMove off its line and don't punch.")
        case .wind: return ("💨 WIND", "It pushes your fist up or down.\nKeep correcting your aim.")
        case .ice: return ("❄️ ICE GLOVE", "Bump it and your next round is sluggish.\nA PERFECT shatters it. Or just dodge.")
        case .decoy: return ("👥 DECOY", "Only one fist is real.\nThe fake fades away before the punch.")
        }
    }

    /// Chance of each hazard. The total must stay at or below 1.
    static func table(mode: GameMode, level: Int, boss: Boss?) -> [(Hazard, Double)] {
        switch mode {
        case .endless, .daily:
            // Introduced one at a time.
            let schedule: [(hazard: Hazard, fromLevel: Int, chance: Double)] =
                [(.spike, 3, 0.15), (.wind, 4, 0.12), (.ice, 5, 0.12), (.decoy, 6, 0.12)]
            return schedule.filter { level >= $0.fromLevel }.map { ($0.hazard, $0.chance) }
        case .boss: return boss?.hazards ?? []
        case .duel: return [(.spike, 0.1)]
        }
    }

    /// `roll` is 0...1.
    static func pick(roll: Double, from table: [(Hazard, Double)]) -> Hazard? {
        var limit = 0.0
        for (hazard, chance) in table {
            limit += chance
            if roll < limit { return hazard }
        }
        return nil
    }
}
