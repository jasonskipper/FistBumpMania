import Foundation

/// Everything random about one round, decided up front.
///
/// Nothing here depends on how the player is doing, so in the Daily Challenge
/// round N of a given day is the same for everyone and on every retry.
/// Chances (hazards, feints, orbs) are stored as 0...1 rolls; the scene compares
/// them with the current difficulty.
struct RoundPlan: Equatable {
    static let maxWindups = 4

    let height: Double        // 0 = lowest lane position, 1 = highest
    let bobPhase: Double      // radians
    let wait: Double          // seconds before the first wind-up
    let windupRoll: Double    // -1...1, scaled by the bot's jitter
    let hazardRoll: Double
    let feintRolls: [Double]  // one per wind-up; after the last there are no more feints
    let feintWaits: [Double]
    let orbRoll: Double
    let orbHeight: Double
    let orb: OrbKind
    let moveRoll: Double      // which boss move
    let sideRoll: Double      // wind direction

    init(rng: GameRNG, allowHearts: Bool) {
        height = rng.double(in: 0...1)
        bobPhase = rng.double(in: 0...(2 * .pi))
        wait = rng.double(in: 0.8...1.6)
        windupRoll = rng.double(in: -1...1)
        hazardRoll = rng.double(in: 0...1)
        feintRolls = (0..<RoundPlan.maxWindups).map { _ in rng.double(in: 0...1) }
        feintWaits = (0..<RoundPlan.maxWindups).map { _ in rng.double(in: 0.5...0.9) }
        orbRoll = rng.double(in: 0...1)
        orbHeight = rng.double(in: 0...1)
        orb = OrbKind.random(allowHearts: allowHearts, rng: rng)
        moveRoll = rng.double(in: 0...1)
        sideRoll = rng.double(in: 0...1)
    }

    /// Round `round` (0-based) of the Daily Challenge for `day` (yyyymmdd).
    static func daily(day: Int, round: Int) -> RoundPlan {
        let seed = UInt64(day) &* 1_000_003 &+ UInt64(round)
        return RoundPlan(rng: GameRNG(seed: seed), allowHearts: true)
    }

    func feints(windup: Int, chance: Double) -> Bool {
        windup < feintRolls.count && feintRolls[windup] < chance
    }
}
