import CoreGraphics

/// Where the two fists are and what happens when they meet. No drawing, sound or
/// randomness, so the punch rules can be unit-tested.
struct FistSim {
    enum Event: Equatable {
        case bump       // both punched and met
        case tooEarly   // you punched before the bot did
        case ouch       // the bot reached a fist that never punched
        case missed     // both punched but slid past each other
        case dodged     // a dodgeable fist flew past
    }

    // Layout
    var fistSize: CGFloat = 90
    var playerRestX: CGFloat = 0
    var botRestX: CGFloat = 0
    /// How far the bot pulls back before punching.
    var pullback: CGFloat { fistSize * 0.8 }

    // Positions
    var playerX: CGFloat = 0
    var playerY: CGFloat = 0
    var botX: CGFloat = 0
    var botY: CGFloat = 0

    // This round
    var speed: CGFloat = 480
    var playerHalf: CGFloat = 36
    var botHalf: CGFloat = 36
    /// Not punching and staying off its line counts as a dodge instead of a hit.
    var dodgeable = false
    var playerLaunched = false
    var botLaunched = false
    private(set) var passed = false
    private(set) var dodging = false

    /// Fists further apart than this vertically slide past each other.
    var reach: CGFloat { (playerHalf + botHalf) * 1.05 }
    var canLaunch: Bool { !playerLaunched && !dodging && !passed }

    mutating func startRound() {
        playerLaunched = false
        botLaunched = false
        passed = false
        dodging = false
        playerX = playerRestX
        botX = botRestX
    }

    mutating func move(_ dt: CGFloat) {
        if playerLaunched { playerX += speed * dt }
        if botLaunched { botX -= speed * dt }
    }

    /// Call after `move`. Returns the round's outcome once it is decided.
    mutating func collide() -> Event? {
        if passed {
            guard playerX - botX > playerHalf + botHalf else { return nil }
            passed = false
            return dodgeable ? .dodged : .missed
        }
        if dodging {
            guard botX < playerRestX - fistSize else { return nil }
            dodging = false
            return .dodged
        }
        let overlap = (playerX + playerHalf) - (botX - botHalf)
        guard overlap > 0 else { return nil }
        let apart = abs(playerY - botY) > reach

        if playerLaunched && botLaunched {
            if apart { passed = true; return nil }
            separate(overlap)
            return .bump
        }
        if playerLaunched {
            separate(overlap)
            return .tooEarly
        }
        if dodgeable && apart { dodging = true; return nil }
        botX += overlap
        return .ouch
    }

    mutating func retract(_ dt: CGFloat) {
        playerX = max(playerRestX, playerX - 1800 * dt)
        botX = min(botRestX, botX + 1800 * dt)
    }

    private mutating func separate(_ overlap: CGFloat) {
        playerX -= overlap / 2
        botX += overlap / 2
    }

    // MARK: - Grading a bump

    /// Seconds between the two punches (positive = you were early).
    var timingError: CGFloat {
        ((playerX - playerRestX) - (botRestX + pullback - botX)) / speed
    }
    /// Vertical gap in fist heights (positive = you were too high).
    var alignmentError: CGFloat { (playerY - botY) / fistSize }

    func grades(timingScale: CGFloat = 1, alignScale: CGFloat = 1) -> (timing: Grade, alignment: Grade, overall: Grade) {
        let t = Grading.timingGrade(error: timingError, scale: timingScale)
        let a = Grading.alignmentGrade(offset: alignmentError, scale: alignScale)
        return (t, a, min(t, a))
    }
}
