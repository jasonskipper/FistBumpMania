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

    var multiplier: Int { Grading.multiplier(combo: combo) }

    /// Applies a bump result. `bonus` multiplies points (e.g. Double Points powerup).
    @discardableResult
    mutating func applyBump(_ grade: Grade, bonus: Int = 1) -> (points: Int, healed: Bool) {
        bumps += 1
        switch grade {
        case .perfect, .great: combo += 1
        case .good: break
        case .weak: combo = 0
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
        let pts = grade.points * multiplier * bonus
        score += pts
        return (pts, healed)
    }

    mutating func applyDamage() {
        combo = 0
        perfectStreak = 0
        health -= 1
    }

    mutating func heal() -> Bool {
        guard health < GameState.maxHealth else { return false }
        health += 1
        return true
    }
}
