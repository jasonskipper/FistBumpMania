import Foundation

/// Score / combo / health bookkeeping. Plain value type so it is easy to test.
struct GameState {
    static let maxHealth = 5
    static let startHealth = 3

    var score = 0
    var combo = 0
    var bumps = 0
    var perfectStreak = 0
    var health = GameState.startHealth

    // Fever: a run of clean hits gives a few rounds of double points.
    static let feverHits = 10
    static let feverRounds = 5
    private(set) var feverMeter = 0
    private(set) var feverLeft = 0
    var inFever: Bool { feverLeft > 0 }

    var multiplier: Int { Grading.multiplier(combo: combo) }

    /// Applies a bump result. `bonus` multiplies points (e.g. Double Points powerup).
    @discardableResult
    mutating func applyBump(_ grade: Grade, bonus: Int = 1) -> (points: Int, healed: Bool) {
        bumps += 1
        switch grade {
        case .perfect, .great: hit()
        case .good: break
        case .weak: combo = 0; feverMeter = 0
        }
        var healed = false
        switch grade {
        case .perfect:
            perfectStreak += 1
            if perfectStreak >= 3 {
                perfectStreak = 0
                if health < GameState.maxHealth { health += 1; healed = true }
            }
        case .great: break
        case .good, .weak: perfectStreak = 0
        }
        let pts = grade.points * multiplier * bonus * (inFever ? 2 : 1)
        score += pts
        return (pts, healed)
    }

    private mutating func hit() {
        combo += 1
        if !inFever { feverMeter += 1 }
    }

    @discardableResult
    mutating func applyDodge(bonus: Int = 1) -> Int {
        bumps += 1
        hit()
        let pts = 75 * multiplier * bonus * (inFever ? 2 : 1)
        score += pts
        return pts
    }

    /// Counts Fever down or starts it. Returns true when it starts.
    mutating func endRound() -> Bool {
        if inFever {
            feverLeft -= 1
        } else if feverMeter >= GameState.feverHits {
            startFever()
            return true
        }
        return false
    }

    mutating func startFever(rounds: Int = GameState.feverRounds) {
        feverMeter = 0
        feverLeft = rounds
    }

    mutating func applyDamage() {
        combo = 0
        feverMeter = 0
        feverLeft = 0
        perfectStreak = 0
        health -= 1
    }

    mutating func heal() -> Bool {
        guard health < GameState.maxHealth else { return false }
        health += 1
        return true
    }
}
