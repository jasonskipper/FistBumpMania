import SpriteKit
import UIKit

/// Gameplay orchestrator. The bot wanders up and down, then LOCKS onto a height
/// (red guide line) and winds up. Drag to line your fist up, release to punch.
/// Timing + height alignment together decide the grade.
final class GameScene: SKScene {

    // MARK: - Types

    enum Phase {
        case intro, waiting, windup, flying, resolved, between, gameOver
        case practice   // tutorial: line up, no punching
        case hold       // tutorial: frozen until you let go
    }
    enum Next { case round, nextBoss, nextLesson, over(title: String, won: Bool) }

    // MARK: - Config

    let mode: GameMode
    /// Boss runs start here (0-based).
    var startBoss: Int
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
    var decoyFist = SKSpriteNode()
    let decoyTag = SKLabelNode()
    let decoyLine = SKShapeNode()
    /// Red light behind the opponent while it winds up.
    let botGlow = Art.icon("glow", size: 100)
    let decoyGlow = Art.icon("glow", size: 100)
    /// Big picture on boss intros, tips and results.
    let showcase = SKSpriteNode()
    let feverGlow = SKShapeNode()
    let hud = HUD()
    let bannerLabel = SKLabelNode()
    let subLabel = SKLabelNode()
    let hintLabel = SKLabelNode()
    let coachLabel = SKLabelNode()
    let skipButton = SKNode()
    var effects: Effects!
    var orb: OrbNode?
    var built = false

    // MARK: - State

    var phase: Phase = .intro
    var nextStep: Next = .round
    var state = GameState()
    var powerups = ActivePowerups()
    var profile = BotProfile.rookie
    var hazard: Hazard?
    var bossMove: BossMove?
    var decoyOffset: CGFloat = 0
    var gustIn: TimeInterval = 0
    var frozen = false          // sluggish aim this round
    var freezeNext = false
    var isSecondPunch = false   // this round follows straight on from the last
    var secondPunchNext = false
    var heldPlan: RoundPlan?    // round waiting behind a first-time tip
    // Tutorial
    var teaching: Bool          // play the tutorial before the first run
    var lesson: Lesson?
    var lessonRound = 0
    var lessonWins = 0
    var aimHeld: TimeInterval = 0
    var startsAfterBanner = false
    var roundsPlayed = 0        // since the scene opened, across retries
    #if DEBUG
    /// Test hook: `-hazard ice` puts that hazard in every round.
    var forcedHazard = GameScene.launchValue("-hazard").flatMap(Hazard.init(rawValue:))
    #endif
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
    static func launchValue(_ flag: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
    var autopilotOn = ProcessInfo.processInfo.arguments.contains("-autoplay")
    var autoFireIn: TimeInterval?
    var autoRestartIn: TimeInterval = 1.5
    #endif

    // MARK: - Difficulty

    var level: Int {
        if lesson != nil { return 1 }
        switch mode {
        case .endless: return 1 + state.bumps / 4
        case .daily: return 1 + roundIndex / 4   // by round, so it is the same for everyone
        case .boss: return 1 + Int(Double(bossIndex) * 1.3)
        case .duel: return 3 + duelRounds / 2
        }
    }
    var boss: Boss? { mode == .boss && lesson == nil ? Campaign.bosses[min(bossIndex, Campaign.bosses.count - 1)] : nil }
    var angry: Bool { boss?.isAngry(hp: bossHP) ?? false }
    var isRally: Bool { mode == .endless || mode == .daily }
    var difficulty: Double { isRally && lesson == nil ? Difficulty.rally(level: level).level : Double(level) }
    var flySpeed: CGFloat { Difficulty.speed(difficulty) * profile.speedScale * (angry ? 1.1 : 1) }
    var baseWindup: Double {
        Difficulty.windup(difficulty) * profile.windupScale * (angry ? 0.88 : 1) * (lesson != nil ? 1.4 : 1)
    }

    // MARK: - Init

    init(size: CGSize, mode: GameMode, startBoss: Int = 0, teaching: Bool = false) {
        self.mode = mode
        self.teaching = teaching
        self.startBoss = startBoss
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

        Art.preload(skin: Store.wallet.selected)
        background = SKSpriteNode(texture: Art.background(size: size, theme: mode.theme))
        background.anchorPoint = .zero
        background.zPosition = -10
        world.addChild(background)

        centerLine.zPosition = 1
        world.addChild(centerLine)
        guideLine.zPosition = 2
        guideLine.alpha = 0
        world.addChild(guideLine)

        playerFist = SKSpriteNode(texture: Art.playerFist(Store.wallet.selected))
        botFist = SKSpriteNode(texture: Art.foe("roy"))
        Art.anchorFist(playerFist, facingLeft: false)
        Art.anchorFist(botFist, facingLeft: true)
        playerFist.zPosition = 5
        botFist.zPosition = 6
        world.addChild(playerFist)
        world.addChild(botFist)

        botTag.fontName = gameFont
        botTag.fontSize = 13
        botTag.verticalAlignmentMode = .bottom
        botTag.zPosition = 1
        botFist.addChild(botTag)

        decoyFist = SKSpriteNode(texture: Art.foe("roy"))
        Art.anchorFist(decoyFist, facingLeft: true)
        decoyFist.zPosition = 6
        decoyFist.isHidden = true
        world.addChild(decoyFist)
        decoyTag.fontName = gameFont
        decoyTag.fontSize = 13
        decoyTag.verticalAlignmentMode = .bottom
        decoyTag.text = Hazard.decoy.tag
        decoyFist.addChild(decoyTag)
        decoyLine.zPosition = 2
        decoyLine.isHidden = true
        world.addChild(decoyLine)

        for (glow, fist) in [(botGlow, botFist), (decoyGlow, decoyFist)] as [(SKSpriteNode, SKSpriteNode)] {
            glow.zPosition = -0.5
            glow.alpha = 0
            fist.addChild(glow)
        }

        showcase.zPosition = 29
        showcase.isHidden = true
        world.addChild(showcase)

        feverGlow.zPosition = 19
        feverGlow.fillColor = .clear
        feverGlow.strokeColor = UIColor(red: 1, green: 0.55, blue: 0.1, alpha: 1)
        feverGlow.lineWidth = 10
        feverGlow.glowWidth = 22
        feverGlow.alpha = 0
        world.addChild(feverGlow)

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
        subLabel.verticalAlignmentMode = .top
        world.addChild(subLabel)

        hintLabel.fontName = gameFont
        hintLabel.fontSize = 18
        hintLabel.fontColor = .white
        hintLabel.zPosition = 30
        world.addChild(hintLabel)

        coachLabel.numberOfLines = 0
        coachLabel.verticalAlignmentMode = .top
        coachLabel.zPosition = 30
        coachLabel.alpha = 0
        world.addChild(coachLabel)

        let skip = SKLabelNode()
        skip.verticalAlignmentMode = .center
        skip.setCentered("SKIP", size: 19, color: .white)
        skip.name = GameScene.skipName
        let touchArea = SKSpriteNode(color: .clear, size: CGSize(width: 100, height: 48))
        touchArea.name = GameScene.skipName
        skipButton.addChild(touchArea)
        skipButton.addChild(skip)
        skipButton.zPosition = 31
        skipButton.isHidden = true
        world.addChild(skipButton)

        Audio.music(mode == .boss ? .boss : .game)
        layout()
        showIntro()
        if teaching { startGame() }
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
        background.texture = Art.background(size: size, theme: mode.theme)
        background.size = size

        sim.fistSize = min(size.width * 0.24, 110)
        sim.playerRestX = fistSize * 0.55
        sim.botRestX = size.width - fistSize * 0.55 - sim.pullback
        centerX = (sim.playerRestX + sim.botRestX + sim.pullback) / 2
        laneMin = size.height * 0.27
        laneMax = size.height * 0.68
        if mode == .boss {   // room for the boss bar, even for a big boss in a hat
            laneMax = min(size.height * 0.62, size.height - topInset(view: view, size: size) - 160 - Art.headroom(fistSize * 1.15, hat: true))
        }
        if sim.playerY == 0 { sim.playerY = (laneMin + laneMax) / 2; targetY = sim.playerY; sim.botY = sim.playerY }
        sim.playerX = playerFist.position.x == 0 ? sim.playerRestX : sim.playerX
        sim.botX = botFist.position.x == 0 ? sim.botRestX : sim.botX
        sizeFists()
        showcase.size = Art.fistSize(fistSize * 1.5)
        showcase.position = CGPoint(x: size.width / 2, y: size.height * 0.33)
        feverGlow.path = CGPath(roundedRect: CGRect(origin: .zero, size: size), cornerWidth: 44, cornerHeight: 44, transform: nil)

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
        subLabel.preferredMaxLayoutWidth = min(size.width - 24, 380)
        hintLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.17)
        coachLabel.preferredMaxLayoutWidth = size.width - 24
        coachLabel.position = CGPoint(x: size.width / 2, y: size.height - top - 32)
        skipButton.position = CGPoint(x: size.width - 48, y: size.height - top - 12)
        applyPositions()
        refreshHUD()
    }

    func applyPositions() {
        playerFist.position = CGPoint(x: sim.playerX, y: sim.playerY)
        botFist.position = CGPoint(x: sim.botX, y: sim.botY + botJitter)
        if !decoyFist.isHidden {
            // Identical to the real fist in every way but where it is.
            decoyFist.position = CGPoint(x: sim.botX, y: sim.botY + decoyOffset - botJitter)
            decoyFist.size = botFist.size
            decoyGlow.alpha = botGlow.alpha
            decoyGlow.size = botGlow.size
            decoyTag.position = botTag.position
            decoyTag.fontColor = botTag.fontColor
        }
    }

    func sizeFists() {
        playerFist.size = Art.fistSize(fistSize * (powerups.isActive(.giant) ? 1.6 : 1))
        let bot = fistSize * profile.sizeScale
        botFist.size = Art.fistSize(bot)
        botGlow.size = CGSize(width: bot * 2, height: bot * 2)
        botTag.position = CGPoint(x: 0, y: Art.headroom(bot, hat: hazard?.hasOwnFist != true))
    }

    func setMood(_ m: Art.Mood) {
        playerFist.texture = frozen ? Art.frozenFist : Art.playerFist(Store.wallet.selected, m)
    }

    func setFoeMood(_ m: Art.FoeMood) {
        botFist.texture = Art.foe(profile, hazard: hazard, mood: m)
        decoyFist.texture = botFist.texture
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
        bossIndex = startBoss
        freezeNext = false
        secondPunchNext = false
        heldPlan = nil
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-fever") { state.startFever(rounds: 99) }
        #endif
        duelYou = 0; duelBot = 0; duelRounds = 0
        duelProfile = BotProfile.all[rng.int(0..<BotProfile.all.count)]
        bossHP = boss?.hp ?? 0
        nextStep = .round
        bannerLabel.alpha = 0
        subLabel.alpha = 0
        showcase.isHidden = true
        hintLabel.removeAllActions()
        hintLabel.alpha = 0
        startsAfterBanner = false
        if teaching {
            var first = Lesson.aim
            #if DEBUG
            // Test hook: `-tutorial -lesson 2` starts at that lesson.
            first = GameScene.launchValue("-lesson").flatMap(Int.init).flatMap { Lesson(rawValue: $0 - 1) } ?? first
            #endif
            startLesson(first)
        } else if mode == .boss {
            introduceBoss()
        } else {
            beginRound()
        }
    }

    func introduceBoss() {
        guard let boss else { return }
        showcase.texture = Art.foe(boss.profile.art)
        showRoundBanner("BOSS \(bossIndex + 1)\n\(boss.name)", note: boss.tip, duration: 2)
        showcase.isHidden = false
    }

    /// Pauses play for a message. A tap skips it.
    func showRoundBanner(_ text: String, note: String, duration: TimeInterval) {
        // Below the boss name and health bar.
        bannerLabel.position.y = size.height * 0.62
        bannerLabel.setCentered(text, size: 38, color: UIColor(red: 1, green: 0.5, blue: 0.4, alpha: 1))
        subLabel.position.y = size.height * 0.62 - 60
        subLabel.setCentered(note, size: size.width < 390 ? 16 : 18, color: UIColor(white: 1, alpha: 0.85))
        subLabel.alpha = 1
        botTag.text = ""
        decoyFist.isHidden = true
        playerFist.isHidden = true
        botFist.isHidden = true
        bannerLabel.alpha = 1
        timer = duration
        setPhase(.between)
        refreshHUD()
    }

    func profileForRound() -> BotProfile {
        if lesson != nil { return .rookie }
        switch mode {
        case .endless, .daily: return Difficulty.rally(level: level).profile
        case .boss: return boss?.profile ?? .rookie
        case .duel: return duelProfile
        }
    }

    func beginRound() {
        bannerLabel.alpha = 0
        subLabel.alpha = 0
        showcase.isHidden = true
        playerFist.isHidden = false
        botFist.isHidden = false
        slowMoLeft = 0
        world.speed = 1
        profile = profileForRound()
        plan = lesson.map(lessonPlan) ?? heldPlan ?? (mode == .daily
            ? RoundPlan.daily(day: dailyDay, round: roundIndex)
            : RoundPlan(rng: rng, allowHearts: state.health < GameState.maxHealth))
        heldPlan = nil
        windupIndex = 0
        hazard = secondPunchNext ? nil
            : Hazard.pick(roll: plan.hazardRoll, from: Hazard.table(mode: mode, level: level, boss: boss))
        #if DEBUG
        hazard = forcedHazard ?? hazard
        #endif
        if let lesson { hazard = lesson == .dodge ? .spike : nil }
        if let h = hazard, lesson == nil, !Store.seenTips.contains(h.rawValue) {
            // First time: explain it, then play this same round.
            Store.seenTips.insert(h.rawValue)
            heldPlan = plan
            showRoundBanner(h.tip.title, note: h.tip.text, duration: 3)
            if h.hasOwnFist {
                showcase.texture = Art.foe(profile, hazard: h, mood: .calm)
                showcase.isHidden = false
            }
            return
        }
        isSecondPunch = secondPunchNext
        secondPunchNext = false
        // Never a move and a hazard together.
        bossMove = isSecondPunch || hazard != nil ? nil : boss?.move(roll: plan.moveRoll, angry: angry)
        frozen = freezeNext
        freezeNext = false
        setMood(.calm)
        willFeint = false
        sim.startRound()
        sim.dodgeable = hazard?.isDodgeable ?? false
        botFist.alpha = 1
        gustIn = 0
        roundClock = 0
        botJitter = 0

        sizeFists()
        setFoeMood(angry ? .mad : .calm)
        botGlow.alpha = 0
        // Bosses already have their name on screen.
        botTag.text = hazard?.tag ?? (boss == nil ? profile.name : "")
        if hazard == .wind { botTag.text = windDirection > 0 ? "WIND UP" : "WIND DOWN" }
        botTag.fontColor = hazard?.lineColor ?? .white

        botBase = laneMin + (laneMax - laneMin) * CGFloat(plan.height)
        botPhase = CGFloat(plan.bobPhase)
        botAmp = (laneMax - laneMin) * 0.10 * profile.bobScale
        timer = plan.wait
        windupTime = baseWindup * (1 + profile.windupJitter * plan.windupRoll)
        if isSecondPunch {
            timer = 0.3
            effects.popup("AGAIN!", at: CGPoint(x: size.width / 2, y: size.height * 0.2), color: .orange, size: 34)
        }

        decoyFist.isHidden = hazard != .decoy
        decoyLine.isHidden = true
        if hazard == .decoy {
            windupTime *= 1.5   // time to move once the fake fades
            let half = (laneMax - laneMin) / 2
            decoyOffset = botBase > laneMin + half ? -half : half
            decoyFist.alpha = 1
        }

        guideLine.removeAllActions()
        guideLine.alpha = 0
        spawnOrb()
        setPhase(.waiting)
        if lesson == .aim { beginAimPractice() }
        refreshHUD()
    }

    // MARK: - Orbs

    func spawnOrb() {
        orb?.removeFromParent()
        orb = nil
        guard mode != .duel, hazard != .decoy, level >= 2 || mode == .boss, plan.orbRoll < 0.4 else { return }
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
                effects.popup("+1", icon: "heart", at: p, color: .red, size: 34)
            } else {
                state.score += 50
                effects.popup("+50", at: p, color: Grade.perfect.color, size: 30)
            }
            Haptics.success()
            Audio.play(.pickup)
        case .star:
            state.score += 100
            effects.popup("+100", icon: "star", at: p, color: Grade.perfect.color, size: 30)
            Haptics.success()
            Audio.play(.pickup)
        case .power(let pu):
            powerups.activate(pu)
            sizeFists()
            effects.popup(pu.title, icon: pu.icon, at: CGPoint(x: size.width / 2, y: p.y + 40), color: .cyan, size: 34)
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
        if lesson != nil, nodes(at: p).contains(where: { $0.name == GameScene.skipName }) { skipTutorial(); return }
        switch phase {
        case .intro:
            startGame()
        case .gameOver:
            if lastUpdate - phaseEnteredAt > 0.7 { startGame() }
        case .waiting, .windup, .flying, .practice, .hold:
            aiming = true
            lastTouchY = p.y
        case .between:
            if lastUpdate - phaseEnteredAt > 0.4 { timer = 0 }
        case .resolved:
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
        case .hold: releaseFromHold()
        case .waiting where lesson == .release, .windup where lesson == .release:
            effects.popup("NOT YET! KEEP HOLDING", at: CGPoint(x: size.width / 2, y: size.height * 0.2), color: .orange, size: 24)
        case .waiting, .windup, .flying: launchPlayer()
        default: break
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        aiming = false
    }

    /// The skin's decoration, dropped behind the flying fist.
    func dropTrail() {
        guard let image = Store.wallet.selected.trail else { return }
        for i in 0..<4 {
            world.run(.sequence([.wait(forDuration: 0.05 * Double(i)), .run { [weak self] in
                guard let self else { return }
                let l = Art.icon(image, size: self.fistSize * 0.32)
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
        setMood(.punch)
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
            if hazard == .wind { blow(dt) }
            sim.playerY += (targetY - sim.playerY) * min(1, CGFloat(dt) * (frozen ? 4 : 20))
        }

        switch phase {
        case .intro, .gameOver, .hold:
            break

        case .practice:
            updateAimPractice(dt)

        case .between:
            timer -= dt
            if timer <= 0 { startsAfterBanner ? startGame() : beginRound() }

        case .waiting:
            let bob = bossMove == .mirror ? laneMin + laneMax - sim.playerY : clampY(botBase + botAmp * sin(CGFloat(roundClock) * 2 * .pi / 2.6 + botPhase))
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
            // Spiked and icy fists are a warning by themselves.
            if hazard?.hasOwnFist != true { botGlow.alpha = p }
            botJitter = CGFloat.random(in: -3...3) * p
            guideLine.alpha = 0.4 + 0.5 * p
            if bossMove == .fadingGuide {
                guideLine.alpha = max(0, 0.7 - 1.3 * p)
                botFist.alpha = 1 - 0.8 * p
            }
            if hazard == .decoy {
                // Both look real until the fake fades, just before halfway.
                let fade = min(max((p - 0.4) / 0.15, 0), 1)
                decoyFist.alpha = 1 - fade
                decoyLine.alpha = guideLine.alpha * (1 - fade)
            }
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
        if bossMove == .doubleFeint {
            willFeint = hazard == nil && windupIndex < 2
        } else {
            willFeint = hazard == nil && !isSecondPunch && plan.feints(windup: windupIndex, chance: profile.feintChance)
        }
        if bossMove == .stomp && windupIndex == 0 { stomp() }
        // Lock onto the current height and show the guide line.
        let path = drawGuideLine()
        guideLine.alpha = 0.4
        if hazard == .decoy {
            var shift = CGAffineTransform(translationX: 0, y: decoyOffset)
            decoyLine.path = path.copy(using: &shift)
            decoyLine.strokeColor = guideLine.strokeColor
            decoyLine.lineWidth = guideLine.lineWidth
            decoyLine.alpha = guideLine.alpha
            decoyLine.isHidden = false
        }
        setPhase(.windup)
    }

    /// A line across the screen at the opponent's height.
    @discardableResult
    func drawGuideLine() -> CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: sim.botY))
        path.addLine(to: CGPoint(x: size.width, y: sim.botY))
        guideLine.path = path
        guideLine.strokeColor = hazard?.lineColor ?? UIColor(red: 1, green: 0.35, blue: 0.3, alpha: 1)
        guideLine.lineWidth = 5
        return path
    }

    // MARK: - Hazards and boss moves

    var windDirection: CGFloat { plan.sideRoll < 0.5 ? -1 : 1 }

    /// Pushes the fist steadily; dragging works against it.
    func blow(_ dt: Double) {
        guard phase == .waiting || phase == .windup else { return }
        targetY = clampY(targetY + windDirection * (laneMax - laneMin) * 0.25 * CGFloat(dt))
        gustIn -= dt
        if gustIn <= 0 {
            gustIn = 0.09
            effects.gust(direction: windDirection)
        }
    }

    func stomp() {
        let up = targetY < (laneMin + laneMax) / 2
        targetY = clampY(targetY + (up ? 1 : -1) * (laneMax - laneMin) * 0.4)
        effects.popup("STOMP!", at: CGPoint(x: size.width / 2, y: size.height * 0.2), color: .orange, size: 40)
        effects.shake(intensity: 14)
        Haptics.heavy()
        Audio.play(.stomp)
    }

    func finishWindup() {
        botJitter = 0
        if lesson == .release { holdForRelease(); return }
        if willFeint {
            willFeint = false
            effects.popup("FEINT!", at: CGPoint(x: sim.botX - 10, y: sim.botY + fistSize * 0.9), color: .orange, size: 24, life: 0.6)
            guideLine.run(.fadeOut(withDuration: 0.2))
            botGlow.alpha = 0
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
        botGlow.alpha = max(0, botGlow.alpha - CGFloat(dt) * 3)
    }
}
