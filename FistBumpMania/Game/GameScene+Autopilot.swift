import SpriteKit

#if DEBUG
/// Plays by itself for simulator soak testing: launch with -autoplay.
extension GameScene {
    func autopilot(_ dt: Double) {
        guard autopilotOn else { return }
        switch phase {
        case .intro, .gameOver:
            autoRestartIn -= dt
            if autoRestartIn <= 0 { autoRestartIn = 1.5; startGame() }
        case .practice:
            aiming = true
            targetY = sim.botY
        case .hold:
            if lastUpdate - phaseEnteredAt > 0.5 { releaseFromHold() }
        case .windup, .flying:
            if !sim.playerLaunched {
                // Aim at the guide line (or away from it for a spiked fist).
                targetY = clampY(hazard == .spike ? (sim.botY > (laneMin + laneMax) / 2 ? laneMin : laneMax) : sim.botY)
                if hazard != .spike && lesson != .release {
                    if autoFireIn == nil { autoFireIn = max(timer + Double.random(in: -0.04...0.09), 0.01) }
                    autoFireIn! -= dt
                    if autoFireIn! <= 0 { autoFireIn = nil; launchPlayer() }
                }
            }
        default:
            autoFireIn = nil
        }
    }
}
#endif
