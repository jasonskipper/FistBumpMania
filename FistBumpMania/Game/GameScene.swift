import SpriteKit
import UIKit

/// Gameplay orchestrator. The bot wanders up and down, then LOCKS onto a height
/// (red guide line) and winds up. Drag to line your fist up, release to punch.
/// Timing + height alignment together decide the grade.
final class GameScene: SKScene {

    // MARK: - Types

    private enum Phase { case intro, waiting, windup, flying, resolved, between, gameOver }
    private enum Next { case round, nextBoss, over(title: String, won: Bool) }

    // MARK: - Config

    let mode: GameMode
    private let rng = GameRNG()
    private var dailyDay = Store.dailyKey()

    // MARK: - Nodes

    private let world = SKNode()
    private var background = SKSpriteNode()
    private let centerLine = SKShapeNode()
    private let guideLine = SKShapeNode()
    private var playerFist = SKSpriteNode()
    private var botFist = SKSpriteNode()
    private let botTag = SKLabelNode()
    private let hud = HUD()
    private let bannerLabel = SKLabelNode()
    private let subLabel = SKLabelNode()
    private let hintLabel = SKLabelNode()
    private var effects: Effects!
    private var orb: OrbNode?
    private var built = false

    // MARK: - State

    private var phase: Phase = .intro
    private var nextStep: Next = .round
    private var state = GameState()
    private var powerups = ActivePowerups()
    private var profile = BotProfile.rookie
    private var spiky = false
    private var willFeint = false
    private var plan: RoundPlan!
    private var roundIndex = 0   // rounds finished this run
    private var windupIndex = 0  // wind-ups so far this round (feints add more)
    private var bossIndex = 0
    private var bossHP = 0
    private var duelYou = 0
    private var duelBot = 0
    private var duelRounds = 0
    private var duelProfile = BotProfile.rookie

    private var playerLaunched = false
    private var botLaunched = false
    private var passed = false
    private var dodging = false
    private var timer: TimeInterval = 0
    private var windupTime: TimeInterval = 0.6
    private var roundClock: TimeInterval = 0
    private var lastUpdate: TimeInterval = 0
    private var phaseEnteredAt: TimeInterval = 0

    // Slow motion after a PERFECT. Starts once the grade is decided, so it never affects timing.
    private static let slowMoSpeed = 0.25
    private static let slowMoLength: TimeInterval = 0.28
    private var slowMoLeft: TimeInterval = 0

    // Input
    private var aiming = false
    private var lastTouchY: CGFloat = 0
    private var targetY: CGFloat = 0

    // Layout / positions
    private var fistSize: CGFloat = 90
    private var pullback: CGFloat { fistSize * 0.8 }
    private var playerRestX: CGFloat = 0
    private var botRestX: CGFloat = 0
    private var centerX: CGFloat = 0
    private var laneMin: CGFloat = 0
    private var laneMax: CGFloat = 0
    private var playerX: CGFloat = 0
    private var playerY: CGFloat = 0
    private var botX: CGFloat = 0
    private var botY: CGFloat = 0
    private var botBase: CGFloat = 0
    private var botAmp: CGFloat = 0
    private var botPhase: CGFloat = 0
    private var botJitter: CGFloat = 0

    private var playerHalf: CGFloat { fistSize * 0.4 * (powerups.isActive(.giant) ? 1.6 : 1) }
    private var botHalf: CGFloat { fistSize * 0.4 * profile.sizeScale }

    // MARK: - Difficulty

    private var level: Int {
        switch mode {
        case .endless: return 1 + state.bumps / 4
        case .daily: return 1 + roundIndex / 4   // by round, so it is the same for everyone
        case .boss: return 1 + bossIndex * 2
        case .duel: return 3 + duelRounds / 2
        }
    }
    private var flySpeed: CGFloat { min(480 + CGFloat(level - 1) * 28, 900) * profile.speedScale }
    private var baseWindup: Double { max(0.65 - Double(level - 1) * 0.03, 0.28) * profile.windupScale }
    private var spikyChance: Double {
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

    private func layout() {
        guard size.width > 0 else { return }
        background.texture = Art.background(size: size)
        background.size = size

        fistSize = min(size.width * 0.24, 110)
        playerRestX = fistSize * 0.55
        botRestX = size.width - fistSize * 0.55 - pullback
        centerX = (playerRestX + botRestX + pullback) / 2
        laneMin = size.height * 0.27
        laneMax = size.height * 0.68
        if playerY == 0 { playerY = (laneMin + laneMax) / 2; targetY = playerY; botY = playerY }
        playerX = playerFist.position.x == 0 ? playerRestX : playerX
        botX = botFist.position.x == 0 ? botRestX : botX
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

    private func applyPositions() {
        playerFist.position = CGPoint(x: playerX, y: playerY)
        botFist.position = CGPoint(x: botX, y: botY + botJitter)
    }

    private func clampY(_ y: CGFloat) -> CGFloat { min(max(y, laneMin), laneMax) }

    // MARK: - Flow

    private func setPhase(_ p: Phase) {
        phase = p
        phaseEnteredAt = lastUpdate
    }

    private func showIntro() {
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

    private func startGame() {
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

    private func showRoundBanner(_ text: String) {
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

    private func profileForRound() -> BotProfile {
        switch mode {
        case .endless, .daily: return BotProfile.all[((level - 1) / 3) % BotProfile.all.count]
        case .boss: return Campaign.bosses[bossIndex].profile
        case .duel: return duelProfile
        }
    }

    private func beginRound() {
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
        playerLaunched = false
        botLaunched = false
        passed = false
        dodging = false
        roundClock = 0
        playerX = playerRestX
        botX = botRestX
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

    private func spawnOrb() {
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

    private func collect(_ o: OrbNode) {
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

    private func isMenuButton(at p: CGPoint) -> Bool {
        nodes(at: p).contains { $0.name == HUD.menuButtonName }
    }

    private func exitToMenu() {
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
    private func dropTrail() {
        guard let emoji = Store.wallet.selected.trail else { return }
        for i in 0..<4 {
            world.run(.sequence([.wait(forDuration: 0.05 * Double(i)), .run { [weak self] in
                guard let self else { return }
                let l = SKLabelNode(text: emoji)
                l.fontSize = self.fistSize * 0.3
                l.verticalAlignmentMode = .center
                l.position = CGPoint(x: self.playerX - self.fistSize * 0.45,
                                     y: self.playerY + .random(in: -0.2...0.2) * self.fistSize)
                l.zPosition = 3
                self.world.addChild(l)
                l.run(.sequence([.group([.fadeOut(withDuration: 0.4), .scale(to: 0.4, duration: 0.4)]), .removeFromParent()]))
            }]))
        }
    }

    private func launchPlayer() {
        guard !playerLaunched, !dodging, !passed else { return }
        if powerups.isActive(.magnet), phase != .waiting {
            targetY = botY
            playerY += (botY - playerY) * 0.6
        }
        playerLaunched = true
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

        if !playerLaunched {
            playerY += (targetY - playerY) * min(1, CGFloat(dt) * 20)
        }

        switch phase {
        case .intro, .gameOver:
            break

        case .between:
            timer -= dt
            if timer <= 0 { beginRound() }

        case .waiting:
            let bob = clampY(botBase + botAmp * sin(CGFloat(roundClock) * 2 * .pi / 2.6 + botPhase))
            botY += (bob - botY) * min(1, CGFloat(dt) * 6)
            if !botLaunched { botX = max(botRestX, botX - 900 * CGFloat(dt)) }
            timer -= dt
            if timer <= 0 && !playerLaunched { startWindup() }
            stepFists(CGFloat(dt))

        case .windup:
            timer -= dt
            let p = 1 - CGFloat(max(timer, 0) / windupTime)
            let eased = 1 - (1 - p) * (1 - p)
            botX = botRestX + pullback * eased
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

    private func startWindup() {
        timer = windupTime
        Audio.play(.windup)
        willFeint = !spiky && plan.feints(windup: windupIndex, chance: profile.feintChance)
        // Lock onto the current height and show the guide line.
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: botY))
        path.addLine(to: CGPoint(x: size.width, y: botY))
        guideLine.path = path
        guideLine.strokeColor = spiky ? UIColor(red: 0.8, green: 0.4, blue: 1, alpha: 1) : UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1)
        guideLine.lineWidth = 3
        guideLine.alpha = 0.25
        setPhase(.windup)
    }

    private func finishWindup() {
        botJitter = 0
        if willFeint {
            willFeint = false
            effects.popup("FEINT!", at: CGPoint(x: botX - 10, y: botY + fistSize * 0.9), color: .orange, size: 24, life: 0.6)
            guideLine.run(.fadeOut(withDuration: 0.2))
            botFist.colorBlendFactor = 0
            timer = plan.feintWaits[windupIndex]
            windupIndex += 1
            setPhase(.waiting)
        } else {
            botLaunched = true
            setPhase(.flying)
        }
    }

    // MARK: - Fist physics

    private func stepFists(_ dt: CGFloat) {
        if playerLaunched { playerX += flySpeed * dt }
        if botLaunched { botX -= flySpeed * dt }

        if playerLaunched, let o = orb, o.isActive,
           hypot(playerX - o.position.x, playerY - o.position.y) < playerHalf + o.radius {
            collect(o)
        }

        if passed {
            if playerX - botX > playerHalf + botHalf { passed = false; resolvePassed() }
            return
        }
        if dodging {
            if botX < playerRestX - fistSize { dodging = false; resolveDodge() }
            return
        }

        let overlap = (playerX + playerHalf) - (botX - botHalf)
        guard overlap > 0 else { return }

        if playerLaunched && botLaunched {
            let dy = abs(playerY - botY)
            if dy > (playerHalf + botHalf) * 1.05 {
                passed = true   // fists slide past each other
                return
            }
            playerX -= overlap / 2
            botX += overlap / 2
            resolveBump()
        } else if playerLaunched {
            playerX -= overlap / 2
            botX += overlap / 2
            resolveTooEarly()
        } else if spiky && abs(playerY - botY) > (playerHalf + botHalf) * 1.05 {
            dodging = true  // spiked fist flies past your fist harmlessly
            aiming = false
        } else {
            botX += overlap
            resolveOuch()
        }
    }

    private func retract(_ dt: Double) {
        let step = CGFloat(dt) * 1800
        playerX = max(playerRestX, playerX - step)
        botX = min(botRestX, botX + step)
        botFist.colorBlendFactor = max(0, botFist.colorBlendFactor - CGFloat(dt) * 3)
    }

    // MARK: - Outcomes

    /// Where a result message goes for a hit at height `y`: above it, or below if that would cover the HUD.
    /// `line` 0 is the headline, then 1, 2 for the text under it.
    private func messageY(_ y: CGFloat, line: Int = 0) -> CGFloat {
        let hudBottom = size.height - topInset(view: view, size: size) - 6 - (mode == .boss ? 165 : 90)
        let above = y + fistSize * 1.2 + 36 < hudBottom
        if above {
            return y + fistSize * [1.2, 0.75, -1.3][line]
        }
        return y - fistSize * [1.1, 1.5, 1.95][line]
    }

    private func resolveBump() {
        let contact = CGPoint(x: (playerX + playerHalf + botX - botHalf) / 2, y: (playerY + botY) / 2)
        if spiky {
            effects.boom(at: contact, size: fistSize)
            damage("SPIKED!", color: UIColor(red: 0.8, green: 0.4, blue: 1, alpha: 1), at: contact)
            botWinsRound()
            finishRound(delay: 0.8)
            return
        }

        // Timing: how different were the two flight times (positive = you were early).
        let playerFlight = playerX - playerRestX
        let botFlight = botRestX + pullback - botX
        let flightDiff = (playerFlight - botFlight) / flySpeed
        let timingGrade = Grading.timingGrade(error: flightDiff, scale: powerups.isActive(.focus) ? 1.6 : 1)
        // Alignment: vertical gap in fist heights.
        let dy = (playerY - botY) / fistSize
        let alignGrade = Grading.alignmentGrade(offset: dy, scale: powerups.isActive(.giant) ? 1.35 : 1)
        let grade = min(timingGrade, alignGrade)

        let oldMultiplier = state.multiplier
        let result = state.applyBump(grade, bonus: powerups.isActive(.double) ? 2 : 1)
        if result.healed { effects.popup("+❤️", at: CGPoint(x: size.width - 60, y: size.height - 110), color: .red) }

        var notes: [String] = []
        if timingGrade <= .good { notes.append(flightDiff > 0 ? "early" : "late") }
        if alignGrade <= .good { notes.append(dy > 0 ? "too high" : "too low") }
        var detail = "+\(result.points)"
        if !notes.isEmpty { detail += "  (" + notes.joined(separator: ", ") + ")" }

        effects.boom(at: contact, size: fistSize * (grade == .perfect ? 1.6 : 1.1))
        effects.sparks(at: contact, color: grade.color)
        effects.popup(grade.title, at: CGPoint(x: size.width / 2, y: messageY(contact.y)), color: grade.color,
                      size: grade == .perfect ? 46 : 38)
        effects.popup(detail, at: CGPoint(x: size.width / 2, y: messageY(contact.y, line: 1)), color: .white, size: 20)
        grade == .perfect ? Haptics.heavy() : Haptics.medium()
        Audio.play(.bump(grade))
        effects.shake(intensity: grade == .perfect ? 12 : 6)
        if grade >= .great {
            effects.shockwave(at: contact, color: grade.color, size: fistSize * (grade == .perfect ? 1.3 : 0.8))
            effects.shards(at: contact, color: grade.color, count: grade == .perfect ? 18 : 8)
        }
        if grade == .perfect && !Effects.calm {
            slowMoLeft = GameScene.slowMoLength
            world.speed = CGFloat(GameScene.slowMoSpeed)
        }
        if state.multiplier > oldMultiplier {
            effects.popup("🔥 COMBO x\(state.multiplier)!", at: CGPoint(x: size.width / 2, y: messageY(contact.y, line: 2)),
                          color: Grade.perfect.color, size: 28, life: 1)
            Audio.play(.comboUp)
        }

        if mode == .boss {
            let dmg = grade.bossDamage
            bossHP = max(0, bossHP - dmg)
            if dmg > 0 {
                effects.popup("-\(dmg)", at: CGPoint(x: botX, y: contact.y - fistSize * 0.7), color: .red, size: 30)
            }
            if bossHP == 0 { state.score += 300 }
        }
        if mode == .duel {
            if grade >= .great { duelYou += 1 } else { duelBot += 1 }
        }
        finishRound(delay: 0.75)
    }

    private func resolveTooEarly() {
        let p = CGPoint(x: (playerX + botX) / 2, y: (playerY + botY) / 2)
        effects.popup("TOO EARLY!", at: CGPoint(x: size.width / 2, y: messageY(p.y)), color: .orange, size: 34)
        effects.sparks(at: p, color: .orange)
        damage(nil, color: .orange, at: p)
        botWinsRound()
        finishRound(delay: 0.8)
    }

    private func resolveOuch() {
        let p = CGPoint(x: playerX + playerHalf, y: playerY)
        effects.popup("OUCH!", at: CGPoint(x: size.width / 2, y: messageY(p.y)), color: .red, size: 40)
        effects.sparks(at: p, color: .red)
        damage(nil, color: .red, at: p)
        effects.flash(color: .red)
        botWinsRound()
        finishRound(delay: 0.8)
    }

    private func resolvePassed() {
        if spiky { resolveDodge(); return }
        let msg = playerY > botY ? "MISSED — TOO HIGH!" : "MISSED — TOO LOW!"
        effects.popup(msg, at: CGPoint(x: size.width / 2, y: messageY(max(playerY, botY))), color: .orange, size: 28)
        damage(nil, color: .orange, at: CGPoint(x: size.width / 2, y: (playerY + botY) / 2))
        botWinsRound()
        finishRound(delay: 0.8)
    }

    private func resolveDodge() {
        state.bumps += 1
        state.combo += 1
        state.score += 75 * state.multiplier * (powerups.isActive(.double) ? 2 : 1)
        effects.popup("DODGED!", at: CGPoint(x: size.width / 2, y: messageY(playerY)), color: Grade.great.color, size: 42)
        effects.sparks(at: CGPoint(x: playerRestX + fistSize, y: playerY), color: Grade.great.color)
        Haptics.success()
        Audio.play(.dodge)
        if mode == .duel { duelYou += 1 }
        finishRound(delay: 0.6)
    }

    /// Takes a heart (or spends a shield).
    private func damage(_ text: String?, color: UIColor, at p: CGPoint) {
        if let text { effects.popup(text, at: CGPoint(x: size.width / 2, y: messageY(p.y)), color: color, size: 36) }
        if powerups.consumeShield() {
            effects.popup("SHIELD BLOCKED!", at: CGPoint(x: size.width / 2, y: p.y + fistSize * 0.7), color: .cyan, size: 24)
            Haptics.medium()
        } else {
            state.applyDamage()
            Haptics.error()
            Audio.play(.hurt)
        }
        effects.shake(intensity: 10)
    }

    private func botWinsRound() { if mode == .duel { duelBot += 1 } }

    private func finishRound(delay: TimeInterval) {
        powerups.endRound()
        orb?.expire()
        orb = nil
        guideLine.run(.fadeOut(withDuration: 0.25))
        duelRounds += 1
        roundIndex += 1

        nextStep = .round
        switch mode {
        case .endless, .daily:
            if state.health <= 0 { nextStep = .over(title: "GAME OVER", won: false) }
        case .boss:
            if state.health <= 0 {
                nextStep = .over(title: "GAME OVER", won: false)
            } else if bossHP <= 0 {
                nextStep = bossIndex >= Campaign.bosses.count - 1
                    ? .over(title: "YOU WIN!", won: true)
                    : .nextBoss
            }
        case .duel:
            if duelYou >= 3 { nextStep = .over(title: "YOU WIN!", won: true) }
            else if duelBot >= 3 { nextStep = .over(title: "YOU LOSE", won: false) }
        }
        timer = delay
        setPhase(.resolved)
        refreshHUD()
    }

    private func advance() {
        switch nextStep {
        case .round:
            beginRound()
        case .nextBoss:
            bossIndex += 1
            bossHP = Campaign.bosses[bossIndex].hp
            showRoundBanner("BOSS \(bossIndex + 1)\n\(Campaign.bosses[bossIndex].name)")
        case .over(let title, let won):
            endGame(title: title, color: won ? Grade.perfect.color : .red, won: won)
        }
    }

    private func endGame(title: String, color: UIColor, won: Bool) {
        Audio.play(won ? .win : .gameOver)
        let newBest = Store.submit(score: state.score, mode: mode)
        let coins = Wallet.reward(score: state.score)
        Store.wallet.earn(coins)
        setPhase(.gameOver)
        // Results get the middle of the screen to themselves.
        playerFist.isHidden = true
        botFist.isHidden = true
        bannerLabel.position.y = size.height * 0.62
        subLabel.position.y = size.height * 0.62 - 45
        bannerLabel.setCentered(title, size: 44, color: color)
        bannerLabel.alpha = 1
        let summary = "Score: \(state.score)\nBest: \(Store.best(mode))" + (newBest ? "\nNEW BEST!" : "") + (coins > 0 ? "\n🪙 +\(coins)" : "")
        subLabel.setCentered(summary, size: 19, color: UIColor(white: 1, alpha: 0.85))
        subLabel.alpha = 1
        hintLabel.text = "TAP TO TRY AGAIN"
        Effects.pulse(hintLabel)
        refreshHUD()
    }

    private func refreshHUD() {
        var m = HUDModel()
        m.visible = phase != .intro
        m.score = state.score
        m.combo = state.combo
        m.multiplier = state.multiplier
        m.level = level
        m.health = state.health
        m.showHealth = mode != .duel
        m.powerups = powerups.list
        if mode == .boss {
            let b = Campaign.bosses[min(bossIndex, Campaign.bosses.count - 1)]
            m.bossName = "BOSS \(bossIndex + 1): \(b.name)"
            m.bossFraction = CGFloat(bossHP) / CGFloat(b.hp)
        }
        if mode == .duel { m.duel = (duelYou, duelBot) }
        hud.refresh(m)
    }

    // MARK: - Debug autopilot (simulator soak testing: launch with -autoplay)

    #if DEBUG
    private var autoFireIn: TimeInterval?
    private var autoRestartIn: TimeInterval = 1.5

    private func autopilot(_ dt: Double) {
        guard ProcessInfo.processInfo.arguments.contains("-autoplay") else { return }
        switch phase {
        case .intro, .gameOver:
            autoRestartIn -= dt
            if autoRestartIn <= 0 { autoRestartIn = 1.5; if phase == .intro { startGame() } else { startGame() } }
        case .windup, .flying:
            if !playerLaunched {
                // Aim at the guide line (or away from it for a spiked fist).
                targetY = clampY(spiky ? (botY > (laneMin + laneMax) / 2 ? laneMin : laneMax) : botY)
                if !spiky {
                    if autoFireIn == nil { autoFireIn = max(timer + Double.random(in: -0.04...0.09), 0.01) }
                    autoFireIn! -= dt
                    if autoFireIn! <= 0 { autoFireIn = nil; launchPlayer() }
                }
            }
        default:
            autoFireIn = nil
        }
    }
    #endif
}
