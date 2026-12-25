import Foundation

/// A boss's special trick for a round.
enum BossMove: CaseIterable {
    case doubleFeint   // fakes twice, then punches
    case secondPunch   // after a bump, a quick second punch
    case stomp         // knocks your fist off its line as the wind-up starts
    case fadingGuide   // the guide line and fist fade during the wind-up
    case mirror        // moves opposite to you until it locks on
}

struct Boss {
    let name: String
    let profile: BotProfile
    let hp: Int
    var moves: [BossMove] = []
    /// How often it uses a move (more when angry).
    var moveChance = 0.6
    var hazards: [(Hazard, Double)] = []
    /// Shown when the fight starts.
    let tip: String

    /// `roll` is 0...1.
    func move(roll: Double, angry: Bool) -> BossMove? {
        let chance = angry ? min(1, moveChance + 0.25) : moveChance
        guard !moves.isEmpty, roll < chance else { return nil }
        return moves[min(Int(roll / chance * Double(moves.count)), moves.count - 1)]
    }

    /// Below half health a boss gets faster and uses its moves more.
    func isAngry(hp left: Int) -> Bool { left > 0 && left * 2 <= hp }
}

enum Campaign {
    static let bosses: [Boss] = [
        Boss(name: "ROOKIE ROY", profile: .rookie, hp: 5, tip: "Just the warm-up."),
        Boss(name: "TRICKY TINA", profile: .trickster, hp: 7, moves: [.doubleFeint], moveChance: 0.5,
             tip: "She fakes twice. Wait for the real one."),
        Boss(name: "SPEEDY SAM", profile: .speedster, hp: 8, moves: [.secondPunch], moveChance: 0.5,
             tip: "He throws a quick second punch."),
        Boss(name: "BIG BRUNO", profile: .bruiser, hp: 10, moves: [.stomp], hazards: [(.spike, 0.1)],
             tip: "His stomp knocks your aim off."),
        Boss(name: "NINJA NIKO", profile: .ninja, hp: 12, moves: [.fadingGuide], hazards: [(.decoy, 0.2)],
             tip: "He fades away. Remember where he was."),
        Boss(name: "MIRROR MAX", profile: .mirror, hp: 10, moves: [.mirror], moveChance: 1, hazards: [(.spike, 0.1)],
             tip: "He moves opposite to you. Meet in the middle."),
        Boss(name: "FROSTY FAY", profile: .frosty, hp: 11, hazards: [(.ice, 0.5), (.wind, 0.2)],
             tip: "Shatter her ice with a PERFECT, or dodge it."),
        Boss(name: "THE CHAMP", profile: .champ, hp: 15, moves: BossMove.allCases, moveChance: 0.65,
             hazards: [(.spike, 0.08), (.ice, 0.08), (.decoy, 0.08), (.wind, 0.08)],
             tip: "Knows everyone's moves. Good luck."),
    ]
}
