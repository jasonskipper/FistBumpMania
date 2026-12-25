import UIKit

/// How an opponent behaves. Multipliers apply on top of the level's base speed/wind-up.
struct BotProfile {
    let name: String
    let speedScale: CGFloat
    let windupScale: Double
    /// Random +/- variation of the wind-up length (0 = perfectly learnable).
    let windupJitter: Double
    /// Chance of a fake wind-up that never launches.
    let feintChance: Double
    let sizeScale: CGFloat
    /// How much it wanders up and down while idle.
    let bobScale: CGFloat
    let tint: UIColor

    static let rookie = BotProfile(name: "ROOKIE", speedScale: 0.9, windupScale: 1.15, windupJitter: 0,
                                   feintChance: 0, sizeScale: 1.0, bobScale: 0.8, tint: .white)
    static let trickster = BotProfile(name: "TRICKSTER", speedScale: 1.0, windupScale: 1.0, windupJitter: 0,
                                      feintChance: 0.3, sizeScale: 1.0, bobScale: 1.0,
                                      tint: UIColor(red: 0.6, green: 1, blue: 0.6, alpha: 1))
    static let speedster = BotProfile(name: "SPEEDSTER", speedScale: 1.25, windupScale: 0.8, windupJitter: 0,
                                      feintChance: 0, sizeScale: 0.9, bobScale: 1.2,
                                      tint: UIColor(red: 1, green: 0.9, blue: 0.4, alpha: 1))
    static let bruiser = BotProfile(name: "BRUISER", speedScale: 0.85, windupScale: 1.25, windupJitter: 0,
                                    feintChance: 0, sizeScale: 1.4, bobScale: 0.6,
                                    tint: UIColor(red: 1, green: 0.6, blue: 0.4, alpha: 1))
    static let ninja = BotProfile(name: "NINJA", speedScale: 1.1, windupScale: 1.0, windupJitter: 0.35,
                                  feintChance: 0.15, sizeScale: 0.95, bobScale: 1.4,
                                  tint: UIColor(red: 0.7, green: 0.7, blue: 1, alpha: 1))

    // Boss-only opponents.
    static let mirror = BotProfile(name: "MIRROR", speedScale: 1.0, windupScale: 1.1, windupJitter: 0,
                                   feintChance: 0, sizeScale: 1.0, bobScale: 1.0,
                                   tint: UIColor(red: 0.8, green: 0.95, blue: 1, alpha: 1))
    static let frosty = BotProfile(name: "FROSTY", speedScale: 1.0, windupScale: 1.1, windupJitter: 0.1,
                                   feintChance: 0, sizeScale: 1.0, bobScale: 1.0,
                                   tint: UIColor(red: 0.6, green: 0.85, blue: 1, alpha: 1))
    static let champ = BotProfile(name: "CHAMP", speedScale: 1.05, windupScale: 1.15, windupJitter: 0.1,
                                  feintChance: 0.1, sizeScale: 1.15, bobScale: 1.2,
                                  tint: UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1))

    /// The opponents used outside boss fights.
    static let all: [BotProfile] = [.rookie, .trickster, .speedster, .bruiser, .ninja]

    /// The same opponent with only part of its personality (1 = all of it).
    func softened(to k: Double) -> BotProfile {
        BotProfile(name: name, speedScale: 1 + (speedScale - 1) * CGFloat(k), windupScale: 1 + (windupScale - 1) * k,
                   windupJitter: windupJitter * k, feintChance: feintChance * k,
                   sizeScale: sizeScale, bobScale: bobScale, tint: tint)
    }
}
