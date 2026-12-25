import SpriteKit
import UIKit

/// Gameplay orchestrator. The bot wanders up and down, then LOCKS onto a height
/// (red guide line) and winds up. Drag to line your fist up, release to punch.
/// Timing + height alignment together decide the grade.
final class GameScene: SKScene {

    // MARK: - Types

    enum Phase { case intro, waiting, windup, flying, resolved, between, gameOver }
    enum Next { case round, nextBoss, over(title: String, won: Bool) }

    // MARK: - Config

    let mode: GameMode
    let rng = GameRNG()
    var dailyDay = Store.dailyKey()

    // MARK: - Nodes

    let world = SKNode()
    var background = SKSpriteNode()
    let centerLine = SKShapeNode()
    let guideLine = SKShapeNode()
    var playerFist = SKSpriteNode()
    var botFist = SKSpriteNode()
    let botTag = SKLabelNode()
    let hud = HUD()
    let bannerLabel = SKLabelNode()
    let subLabel = SKLabelNode()
    let hintLabel = SKLabelNode()
    var effects: Effects!
    var orb: OrbNode?
    var built = false

    // MARK: - State

    var phase: Phase = .intro
    var nextStep: Next = .round
    var state = GameState()
    var powerups = ActivePowerups()
    var profile = BotProfile.rookie
    var spiky = false
    var willFeint = false
    var plan: RoundPlan!
    var roundIndex = 0   // rounds finished this run
    var windupIndex = 0  // wind-ups so far this round (feints add more)
    var bossIndex = 0
    var bossHP = 0
    var duelYou = 0
    var duelBot = 0
    var duelRounds = 0
    var duelProfile = BotProfile.rookie

    var sim = FistSim()
    var timer: TimeInterval = 0
    var windupTime: TimeInterval = 0.6
    var roundClock: TimeInterval = 0
    var lastUpdate: TimeInterval = 0
    var phaseEnteredAt: TimeInterval = 0

    // Slow motion after a PERFECT. Starts once the grade is decided, so it never affects timing.
    static let slowMoSpeed = 0.25
    static let slowMoLength: TimeInterval = 0.28
    var slowMoLeft: TimeInterval = 0

    // Input
    var aiming = false
    var lastTouchY: CGFloat = 0
    var targetY: CGFloat = 0

    // Layout / positions
    var fistSize: CGFloat { sim.fistSize }
    var centerX: CGFloat = 0
    var laneMin: CGFloat = 0
    var laneMax: CGFloat = 0
    var botBase: CGFloat = 0
    var botAmp: CGFloat = 0
    var botPhase: CGFloat = 0
    var botJitter: CGFloat = 0

    var playerHalf: CGFloat { fistSize * 0.4 * (powerups.isActive(.giant) ? 1.6 : 1) }
    var botHalf: CGFloat { fistSize * 0.4 * profile.sizeScale }

    #if DEBUG
    var autoFireIn: TimeInterval?
    var autoRestartIn: TimeInterval = 1.5
    #endif

    // MARK: - Difficulty

    var level: Int {
        switch mode {
        case .endless: return 1 + state.bumps / 4
        case .daily: return 1 + roundIndex / 4   // by round, so it is the same for everyone
        case .boss: return 1 + bossIndex * 2
        case .duel: return 3 + duelRounds / 2
        }
    }
    var flySpeed: CGFloat { min(480 + CGFloat(level - 1) * 28, 900) * profile.speedScale }
    var baseWindup: Double { max(0.65 - Double(level - 1) * 0.03, 0.28) * profile.windupScale }
    var spikyChance: Double {
        switch mode {
        case .endless, .daily: return level >= 3 ? 0.15 : 0
        case .boss: return bossIndex >= 2 ? 0.2 : 0
        case .duel: return 0.1
        }
    }

    // MARK: - Init

    init(size: CGSize, mode: GameMode) {
        self.mode = mode
        super.init(size: size)
        scaleMode = .resizeFill
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        guard !built else { return }
        built = true
        backgroundColor = UIColor(red: 0.07, green: 0.08, blue: 0.16, alpha: 1)
        addChild(world)
        effects = Effects(scene: self, world: world)

        background = SKSpriteNode(texture: Art.background(size: size))
        background.anchorPoint = .zero
        background.zPosition = -10
        world.addChild(background)

        centerLine.zPosition = 1
        world.addChild(centerLine)
        guideLine.zPosition = 2
        guideLine.alpha = 0
        world.addChild(guideLine)

        playerFist = SKSpriteNode(texture: Art.playerFist(Store.wallet.selected))
        botFist = SKSpriteNode(texture: Art.fist(.bot))
        playerFist.zPosition = 5
        botFist.zPosition = 6
        world.addChild(playerFist)
        world.addChild(botFist)

        botTag.fontName = gameFont
        botTag.fontSize = 13
        botTag.verticalAlignmentMode = .bottom
        botTag.zPosition = 1
        botFist.addChild(botTag)

        world.addChild(hud)

        bannerLabel.fontName = gameFont
        bannerLabel.fontSize = 44
        bannerLabel.zPosition = 30
        bannerLabel.numberOfLines = 0
        bannerLabel.verticalAlignmentMode = .center
        world.addChild(bannerLabel)

        subLabel.fontName = gameFont
        subLabel.fontSize = 19
        subLabel.fontColor = UIColor(white: 1, alpha: 0.85)
        subLabel.zPosition = 30
        subLabel.numberOfLines = 0
        subLabel.preferredMaxLayoutWidth = 330
        subLabel.verticalAlignmentMode = .top
        world.addChild(subLabel)

        hintLabel.fontName = gameFont
        hintLabel.fontSize = 18
        hintLabel.fontColor = UIColor(white: 1, alpha: 0.5)
        hintLabel.zPosition = 30
        world.addChild(hintLabel)

        layout()
        showIntro()
        #if DEBUG
        // Test hook: `-gameover` shows the end of a run.
        if ProcessInfo.processInfo.arguments.contains("-gameover") {
            startGame()
            state.score = 1250
            endGame(title: "GAME OVER", color: .red, won: false)
        }
        #endif
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard built else { return }
        layout()
    }

    func layout() {
        guard size.width > 0 else { return }
        background.texture = Art.background(size: size)
        background.size = size

        sim.fistSize = min(size.width * 0.24, 110)
        sim.playerRestX = fistSize * 0.55
        sim.botRestX = size.width - fistSize * 0.55 - sim.pullback
        centerX = (sim.playerRestX + sim.botRestX + sim.pullback) / 2
        laneMin = size.height * 0.27
        laneMax = size.height * 0.68
        if sim.playerY == 0 { sim.playerY = (laneMin + laneMax) / 2; targetY = sim.playerY; sim.botY = sim.playerY }
        sim.playerX = playerFist.position.x == 0 ? sim.playerRestX : sim.playerX
        sim.botX = botFist.position.x == 0 ? sim.botRestX : sim.botX
        playerFist.size = CGSize(width: fistSize, height: fistSize)
        botFist.size = CGSize(width: fistSize * profile.sizeScale, height: fistSize * profile.sizeScale)
        botTag.position = CGPoint(x: 0, y: botFist.size.height * 0.5 + 2)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: centerX, y: laneMin - fistSize * 0.6))
        path.addLine(to: CGPoint(x: centerX, y: laneMax + fistSize * 0.6))
        centerLine.path = path
        centerLine.strokeColor = UIColor(white: 1, alpha: 0.22)
        centerLine.lineWidth = 3

        let top = topInset(view: view, size: size) + 6
        hud.layout(size: size, top: top)
        bannerLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.78)
        subLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.78 - 80)
        hintLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.17)
        applyPositions()
        refreshHUD()
    }

    func applyPositions() {
        playerFist.position = CGPoint(x: sim.playerX, y: sim.playerY)
        botFist.position = CGPoint(x: sim.botX, y: sim.botY + botJitter)
    }

    func clampY(_ y: CGFloat) -> CGFloat { min(max(y, laneMin), laneMax) }

    // MARK: - Flow

    func setPhase(_ p: Phase) {
        phase = p
        phaseEnteredAt = lastUpdate
    }

    func showIntro() {
        setPhase(.intro)
        bannerLabel.setCentered(mode.title, size: 36, color: Grade.perfect.color)
        bannerLabel.alpha = 1
        subLabel.setCentered(mode.intro, size: 19, color: UIColor(white: 1, alpha: 0.85))
        subLabel.alpha = 1
        let best = Store.best(mode)
        hintLabel.text = best > 0 ? "BEST: \(best)  •  TAP TO START" : "TAP TO START"
        Effects.pulse(hintLabel)
        refreshHUD()
    }

    func startGame() {
        state = GameState()
        powerups = ActivePowerups()
        roundIndex = 0
        dailyDay = Store.dailyKey()
        bossIndex = 0
        duelYou = 0; duelBot = 0; duelRounds = 0
        duelProfile = BotProfile.all[rng.int(0..<BotProfile.all.count)]
        bossHP = mode == .boss ? Campaign.bosses[0].hp : 0
        nextStep = .round
        bannerLabel.alpha = 0
        subLabel.alpha = 0
        hintLabel.removeAllActions()
        hintLabel.alpha = 0
        if mode == .boss { showRoundBanner("BOSS 1\n\(Campaign.bosses[0].name)") } else { beginRound() }
    }

    func showRoundBanner(_ text: String) {
        // Below the boss name and health bar.
        bannerLabel.position.y = size.height * 0.62
        bannerLabel.setCentered(text, size: 38, color: UIColor(red: 1, green: 0.5, blue: 0.4, alpha: 1))
        botTag.text = ""
        playerFist.isHidden = true
        botFist.isHidden = true
        bannerLabel.alpha = 1
        timer = 1.3
        setPhase(.between)
        refreshHUD()
    }

    func profileForRound() -> BotProfile {
        switch mode {
        case .endless, .daily: return BotProfile.all[((level - 1) / 3) % BotProfile.all.count]
        case .boss: return Campaign.bosses[bossIndex].profile
        case .duel: return duelProfile
        }
    }

    func beginRound() {
        bannerLabel.alpha = 0
        playerFist.isHidden = false
        botFist.isHidden = false
        slowMoLeft = 0
        world.speed = 1
        profile = profileForRound()
        plan = mode == .daily
            ? RoundPlan.daily(day: dailyDay, round: roundIndex)
            : RoundPlan(rng: rng, allowHearts: state.health < GameState.maxHealth)
        windupIndex = 0
        spiky = plan.spikeRoll < spikyChance
        willFeint = false
        sim.startRound()
        sim.dodgeable = spiky
        roundClock = 0
        botJitter = 0

        botFist.size = CGSize(width: fistSize * profile.sizeScale, height: fistSize * profile.sizeScale)
        botTag.position = CGPoint(x: 0, y: botFist.size.height * 0.5 + 2)
        botFist.color = spiky ? UIColor(red: 0.6, green: 0.1, blue: 0.9, alpha: 1) : profile.tint
        botFist.colorBlendFactor = spiky ? 0.8 : (profile.tint == .white ? 0 : 0.35)
        botTag.text = spiky ? "⚠️ SPIKED" : profile.name
        botTag.fontColor = spiky ? UIColor(red: 0.8, green: 0.4, blue: 1, alpha: 1) : UIColor(white: 1, alpha: 0.6)

        botBase = laneMin + (laneMax - laneMin) * CGFloat(plan.height)
        botPhase = CGFloat(plan.bobPhase)
        botAmp = (laneMax - laneMin) * 0.10 * profile.bobScale
        timer = plan.wait
        windupTime = baseWindup * (1 + profile.windupJitter * plan.windupRoll)

        guideLine.removeAllActions()
        guideLine.alpha = 0
        spawnOrb()
        setPhase(.waiting)
        refreshHUD()
    }

    // MARK: - Orbs

    func spawnOrb() {
        orb?.removeFromParent()
        orb = nil
        guard mode != .duel, level >= 2 || mode == .boss, plan.orbRoll < 0.4 else { return }
        let o = OrbNode(kind: plan.orb, radius: fistSize * 0.3)
        o.position = CGPoint(x: centerX, y: laneMin + (laneMax - laneMin) * CGFloat(plan.orbHeight))
        o.alpha = 0
        world.addChild(o)
        o.run(.fadeIn(withDuration: 0.25))
        orb = o
    }

    func collect(_ o: OrbNode) {
        let p = o.position
        o.collect()
        switch o.kind {
        case .heart:
            if state.heal() {
                effects.popup("+❤️", at: p, color: .red, size: 34)
            } else {
                state.score += 50
                effects.popup("+50", at: p, color: Grade.perfect.color, size: 30)
            }
            Haptics.success()
            Audio.play(.pickup)
        case .star:
            state.score += 100
            effects.popup("+100 ⭐️", at: p, color: Grade.perfect.color, size: 30)
            Haptics.success()
            Audio.play(.pickup)
        case .power(let pu):
            powerups.activate(pu)
            effects.popup(pu.title, at: CGPoint(x: size.width / 2, y: p.y + 40), color: .cyan, size: 34)
            Haptics.success()
            Audio.play(.powerup)
        case .bomb:
            Audio.play(.boom)
            effects.sparks(at: p, color: .orange, count: 20)
            effects.boom(at: p, size: fistSize)
            damage("BOOM!", color: .orange, at: p)
        }
        refreshHUD()
    }

    // MARK: - Input

    func isMenuButton(at p: CGPoint) -> Bool {
        nodes(at: p).contains { $0.name == HUD.menuButtonName }
    }

    func exitToMenu() {
        view?.presentScene(MenuScene(size: size), transition: .fade(withDuration: 0.3))
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first else { return }
        let p = t.location(in: self)
        if isMenuButton(at: p) { exitToMenu(); return }
        switch phase {
        case .intro:
            startGame()
        case .gameOver:
            if lastUpdate - phaseEnteredAt > 0.7 { startGame() }
        case .waiting, .windup, .flying:
            aiming = true
            lastTouchY = p.y
        case .resolved, .between:
            break
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard aiming, let t = touches.first else { return }
        let y = t.location(in: self).y
        targetY = clampY(targetY + (y - lastTouchY) * 1.15)
        lastTouchY = y
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard aiming else { return }
        aiming = false
        switch phase {
        case .waiting, .windup, .flying: launchPlayer()
        default: break
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        aiming = false
    }

    /// The skin's decoration, dropped behind the flying fist.
    func dropTrail() {
        guard let emoji = Store.wallet.selected.trail else { return }
        for i in 0..<4 {
            world.run(.sequence([.wait(forDuration: 0.05 * Double(i)), .run { [weak self] in
                guard let self else { return }
                let l = SKLabelNode(text: emoji)
                l.fontSize = self.fistSize * 0.3
                l.verticalAlignmentMode = .center
                l.position = CGPoint(x: self.sim.playerX - self.fistSize * 0.45,
                                     y: self.sim.playerY + .random(in: -0.2...0.2) * self.fistSize)
                l.zPosition = 3
                self.world.addChild(l)
                l.run(.sequence([.group([.fadeOut(withDuration: 0.4), .scale(to: 0.4, duration: 0.4)]), .removeFromParent()]))
            }]))
        }
    }

    func launchPlayer() {
        guard sim.canLaunch else { return }
        if powerups.isActive(.magnet), phase != .waiting {
            targetY = sim.botY
            sim.playerY += (sim.botY - sim.playerY) * 0.6
        }
        sim.playerLaunched = true
        Haptics.light()
        Audio.play(.punch)
        dropTrail()
    }

    // MARK: - Update loop

    override func update(_ currentTime: TimeInterval) {
        var dt = lastUpdate == 0 ? 0 : min(currentTime - lastUpdate, 1.0 / 30.0)
        lastUpdate = currentTime
        if slowMoLeft > 0 {
            slowMoLeft -= dt
            dt *= GameScene.slowMoSpeed
            if slowMoLeft <= 0 { world.speed = 1 }
        }
        guard dt > 0, built else { return }
        roundClock += dt

        if !sim.playerLaunched {
            sim.playerY += (targetY - sim.playerY) * min(1, CGFloat(dt) * 20)
        }

        switch phase {
        case .intro, .gameOver:
            break

        case .between:
            timer -= dt
            if timer <= 0 { beginRound() }

        case .waiting:
            let bob = clampY(botBase + botAmp * sin(CGFloat(roundClock) * 2 * .pi / 2.6 + botPhase))
            sim.botY += (bob - sim.botY) * min(1, CGFloat(dt) * 6)
            if !sim.botLaunched { sim.botX = max(sim.botRestX, sim.botX - 900 * CGFloat(dt)) }
            timer -= dt
            if timer <= 0 && !sim.playerLaunched { startWindup() }
            stepFists(CGFloat(dt))

        case .windup:
            timer -= dt
            let p = 1 - CGFloat(max(timer, 0) / windupTime)
            let eased = 1 - (1 - p) * (1 - p)
            sim.botX = sim.botRestX + sim.pullback * eased
            botFist.colorBlendFactor = spiky ? 0.8 + 0.15 * p : 0.55 * p
            if !spiky { botFist.color = UIColor(red: 1, green: 0.15, blue: 0.1, alpha: 1) }
            botJitter = CGFloat.random(in: -3...3) * p
            guideLine.alpha = 0.25 + 0.45 * p
            if timer <= 0 { finishWindup() }
            stepFists(CGFloat(dt))

        case .flying:
            stepFists(CGFloat(dt))

        case .resolved:
            retract(dt)
            timer -= dt
            if timer <= 0 { advance() }
        }

        applyPositions()
        #if DEBUG
        autopilot(dt)
        #endif
    }

    func startWindup() {
        timer = windupTime
        Audio.play(.windup)
        willFeint = !spiky && plan.feints(windup: windupIndex, chance: profile.feintChance)
        // Lock onto the current height and show the guide line.
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: sim.botY))
        path.addLine(to: CGPoint(x: size.width, y: sim.botY))
        guideLine.path = path
        guideLine.strokeColor = spiky ? UIColor(red: 0.8, green: 0.4, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1)
        guideLine.lineWidth = 3
        guideLine.alpha = 0.25
        setPhase(.windup)
    }

    func finishWindup() {
        botJitter = 0
        if willFeint {
            willFeint = false
            effects.popup("FEINT!", at: CGPoint(x: sim.botX - 10, y: sim.botY + fistSize * 0.9), color: .orange, size: 24, life: 0.6)
            guideLine.run(.fadeOut(withDuration: 0.2))
            botFist.colorBlendFactor = 0
            timer = plan.feintWaits[windupIndex]
            windupIndex += 1
            setPhase(.waiting)
        } else {
            sim.botLaunched = true
            setPhase(.flying)
        }
    }

    // MARK: - Fist physics

    func stepFists(_ dt: CGFloat) {
        sim.speed = flySpeed
        sim.playerHalf = playerHalf
        sim.botHalf = botHalf
        sim.move(dt)
        if sim.playerLaunched, let o = orb, o.isActive,
           hypot(sim.playerX - o.position.x, sim.playerY - o.position.y) < playerHalf + o.radius {
            collect(o)
        }
        switch sim.collide() {
        case .bump: resolveBump()
        case .tooEarly: resolveTooEarly()
        case .ouch: resolveOuch()
        case .missed: resolveMissed()
        case .dodged: resolveDodge()
        case nil: if sim.dodging { aiming = false }
        }
    }

    func retract(_ dt: Double) {
        sim.retract(CGFloat(dt))
        botFist.colorBlendFactor = max(0, botFist.colorBlendFactor - CGFloat(dt) * 3)
    }
}
