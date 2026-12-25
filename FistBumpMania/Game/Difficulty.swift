import CoreGraphics
import Foundation

/// How fast and how readable punches are. Climbs quickly at first, then flattens out
/// instead of hitting a wall.
enum Difficulty {
    static let levelsPerOpponent = 3

    /// Punch speed in points per second, before the opponent's own scale.
    static func speed(_ level: Double) -> CGFloat {
        CGFloat(480 + 460 * (1 - exp(-(level - 1) / 12)))
    }

    /// Wind-up length in seconds, before the opponent's own scale.
    static func windup(_ level: Double) -> Double {
        0.28 + 0.37 * exp(-(level - 1) / 9)
    }

    /// Endless and Daily: a new opponent every three levels. Each one starts a little easier
    /// than the last one ended, and shows only part of its personality the first time around.
    static func rally(level: Int) -> (level: Double, profile: BotProfile) {
        let stage = (level - 1) / levelsPerOpponent
        let ramp = [-1, 0, 0.5][(level - 1) % levelsPerOpponent]
        let profile = BotProfile.all[stage % BotProfile.all.count]
        let firstTime = stage < BotProfile.all.count
        return (max(1, Double(level) + ramp), firstTime ? profile.softened(to: 0.6) : profile)
    }
}
