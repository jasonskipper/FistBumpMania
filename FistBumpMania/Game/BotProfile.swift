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

    static let rookie = BotProfile(name: "ROOKIE", speedScale: 0.9, windupScale: 1.15, windupJitter: 0,
                                   feintChance: 0, sizeScale: 1.0, bobScale: 0.8)
    static let trickster = BotProfile(name: "TRICKSTER", speedScale: 1.0, windupScale: 1.0, windupJitter: 0,
                                      feintChance: 0.3, sizeScale: 1.0, bobScale: 1.0)
    static let speedster = BotProfile(name: "SPEEDSTER", speedScale: 1.25, windupScale: 0.8, windupJitter: 0,
                                      feintChance: 0, sizeScale: 0.9, bobScale: 1.2)
    static let bruiser = BotProfile(name: "BRUISER", speedScale: 0.85, windupScale: 1.25, windupJitter: 0,
                                    feintChance: 0, sizeScale: 1.4, bobScale: 0.6)
    static let ninja = BotProfile(name: "NINJA", speedScale: 1.1, windupScale: 1.0, windupJitter: 0.35,
                                  feintChance: 0.15, sizeScale: 0.95, bobScale: 1.4)

    // Boss-only opponents.
    static let mirror = BotProfile(name: "MIRROR", speedScale: 1.0, windupScale: 1.1, windupJitter: 0,
                                   feintChance: 0, sizeScale: 1.0, bobScale: 1.0)
    static let frosty = BotProfile(name: "FROSTY", speedScale: 1.0, windupScale: 1.1, windupJitter: 0.1,
                                   feintChance: 0, sizeScale: 1.0, bobScale: 1.0)
    static let champ = BotProfile(name: "CHAMP", speedScale: 1.05, windupScale: 1.15, windupJitter: 0.1,
                                  feintChance: 0.1, sizeScale: 1.15, bobScale: 1.2)

    /// The opponents used outside boss fights.
    static let all: [BotProfile] = [.rookie, .trickster, .speedster, .bruiser, .ninja]

    /// Which character plays this opponent.
    var art: String {
        switch name {
        case "TRICKSTER": return "tina"
        case "SPEEDSTER": return "sam"
        case "BRUISER": return "bruno"
        case "NINJA": return "niko"
        case "MIRROR": return "max"
        case "FROSTY": return "fay"
        case "CHAMP": return "champ"
        default: return "roy"
        }
    }

    /// The same opponent with only part of its personality (1 = all of it).
    func softened(to k: Double) -> BotProfile {
        BotProfile(name: name, speedScale: 1 + (speedScale - 1) * CGFloat(k), windupScale: 1 + (windupScale - 1) * k,
                   windupJitter: windupJitter * k, feintChance: feintChance * k,
                   sizeScale: sizeScale, bobScale: bobScale)
    }
}
