import SpriteKit
import UIKit

/// Core gameplay. Two fists face off. The bot winds up, then launches.
/// Tap to launch yours — the closer to the bot's launch moment you tap,
/// the closer to the center line you bump, and the more points you get.
final class GameScene: SKScene {

    // MARK: - Types

    private enum Phase { case menu, waiting, windup, flying, resolved, gameOver }

    private enum Grade {
        case perfect, great, good, weak

        var title: String {
            switch self {
            case .perfect: return "PERFECT!"
            case .great: return "GREAT!"
            case .good: return "GOOD"
            case .weak: return "WEAK"
            }
        }
        var points: Int {
            switch self {
            case .perfect: return 100
            case .great: return 50
            case .good: return 25
            case .weak: return 5
            }
        }
        var color: UIColor {
            switch self {
            case .perfect: return UIColor(red: 1.0, green: 0.84, blue: 0.2, alpha: 1)
            case .great: return UIColor(red: 0.4, green: 1.0, blue: 0.5, alpha: 1)
            case .good: return UIColor(red: 0.5, green: 0.8, blue: 1.0, alpha: 1)
            case .weak: return UIColor(white: 0.8, alpha: 1)
            }
        }
        /// Max timing error (seconds) for each grade.
        static func from(timingError t: CGFloat) -> Grade {
            switch t {
            case ..<0.045: return .perfect
            case ..<0.10: return .great
            case ..<0.18: return .good
            default: return .weak
            }
        }
    }

    // MARK: - Tunables

    private let maxHealth = 5
    private let startHealth = 3
    private let fontName = "AvenirNext-Heavy"

    // MARK: - Nodes

    private let world = SKNode()
    private var background = SKSpriteNode()
    private var playerFist = SKSpriteNode()
    private var botFist = SKSpriteNode()
    private let targetLine = SKShapeNode()
    private let scoreLabel = SKLabelNode()
    private let comboLabel = SKLabelNode()
    private let levelLabel = SKLabelNode()
    private let heartsLabel = SKLabelNode()
    private let bannerLabel = SKLabelNode()
    private let subLabel = SKLabelNode()
    private let hintLabel = SKLabelNode()
    private var built = false

    // MARK: - State

    private var phase: Phase = .menu
    private var score = 0
    private var combo = 0
    private var health = 3
    private var bumps = 0
    private var perfectStreak = 0
    private var best = UserDefaults.standard.integer(forKey: "bestScore")

    private var playerLaunched = false
    private var botLaunched = false
    private var timer: TimeInterval = 0
    private var windupTime: TimeInterval = 0.6
    private var lastUpdate: TimeInterval = 0
    private var phaseEnteredAt: TimeInterval = 0
    private var pendingGameOver = false

    // Layout (computed in layout())
    private var fistSize: CGFloat = 90
    private var hitRadius: CGFloat { fistSize * 0.4 }
    private var pullback: CGFloat { fistSize * 0.8 }
    private var playerRestX: CGFloat = 0
    private var botRestX: CGFloat = 0
    private var centerX: CGFloat = 0
    private var fistY: CGFloat = 0
    private var playerX: CGFloat = 0
    private var botX: CGFloat = 0

    private var level: Int { bumps / 4 + 1 }
    private var flySpeed: CGFloat { min(480 + CGFloat(level - 1) * 28, 900) }
    private var currentWindup: TimeInterval { max(0.65 - Double(level - 1) * 0.03, 0.28) }

    // MARK: - Lifecycle

    override func didMove(to view: SKView) {
        guard !built else { return }
        built = true
        backgroundColor = UIColor(red: 0.07, green: 0.08, blue: 0.16, alpha: 1)
        addChild(world)

        background = SKSpriteNode(texture: Art.background(size: size))
        background.anchorPoint = .zero
        background.zPosition = -10
        world.addChild(background)

        targetLine.zPosition = 1
        world.addChild(targetLine)

        playerFist = SKSpriteNode(texture: Art.fist(.player))
        botFist = SKSpriteNode(texture: Art.fist(.bot))
        playerFist.zPosition = 5
        botFist.zPosition = 5
        world.addChild(playerFist)
        world.addChild(botFist)

        for (label, size, align) in [
            (scoreLabel, 34, SKLabelHorizontalAlignmentMode.left),
            (comboLabel, 22, .left),
            (levelLabel, 22, .right),
            (heartsLabel, 26, .right),
        ] as [(SKLabelNode, CGFloat, SKLabelHorizontalAlignmentMode)] {
            label.fontName = fontName
            label.fontSize = size
            label.horizontalAlignmentMode = align
            label.verticalAlignmentMode = .top
            label.zPosition = 20
            world.addChild(label)
        }
        scoreLabel.fontColor = .white
        comboLabel.fontColor = Grade.perfect.color
        levelLabel.fontColor = UIColor(white: 1, alpha: 0.7)

        bannerLabel.fontName = fontName
        bannerLabel.fontSize = 44
        bannerLabel.zPosition = 30
        bannerLabel.numberOfLines = 0
        bannerLabel.verticalAlignmentMode = .center
        world.addChild(bannerLabel)

        subLabel.fontName = fontName
        subLabel.fontSize = 20
        subLabel.fontColor = UIColor(white: 1, alpha: 0.85)
        subLabel.zPosition = 30
        subLabel.numberOfLines = 0
        subLabel.preferredMaxLayoutWidth = 320
        subLabel.verticalAlignmentMode = .top
        world.addChild(subLabel)

        hintLabel.fontName = fontName
        hintLabel.fontSize = 18
        hintLabel.fontColor = UIColor(white: 1, alpha: 0.5)
        hintLabel.zPosition = 20
        world.addChild(hintLabel)

        layout()
        showMenu()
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
        let inset = fistSize * 0.55
        playerRestX = inset
        botRestX = size.width - inset - pullback
        centerX = (playerRestX + botRestX + pullback) / 2
        fistY = size.height * 0.46
        playerFist.size = CGSize(width: fistSize, height: fistSize)
        botFist.size = CGSize(width: fistSize, height: fistSize)
        playerX = playerRestX
        botX = botRestX
        applyPositions()

        let path = CGMutablePath()
        path.move(to: CGPoint(x: centerX, y: fistY - fistSize * 1.3))
        path.addLine(to: CGPoint(x: centerX, y: fistY + fistSize * 1.3))
        targetLine.path = path
        targetLine.strokeColor = UIColor(white: 1, alpha: 0.25)
        targetLine.lineWidth = 3

        let top = max(view?.safeAreaInsets.top ?? 0, 47) + 6
        let side: CGFloat = 20
        scoreLabel.position = CGPoint(x: side, y: size.height - top)
        comboLabel.position = CGPoint(x: side, y: size.height - top - 40)
        heartsLabel.position = CGPoint(x: size.width - side, y: size.height - top)
        levelLabel.position = CGPoint(x: size.width - side, y: size.height - top - 36)
        bannerLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.76)
        subLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.76 - 90)
        hintLabel.position = CGPoint(x: size.width / 2, y: size.height * 0.2)
        updateHUD()
    }

    private func applyPositions() {
        playerFist.position = CGPoint(x: playerX, y: fistY)
        botFist.position = CGPoint(x: botX, y: fistY)
    }

    // MARK: - Flow

    private func setPhase(_ p: Phase) {
        phase = p
        phaseEnteredAt = lastUpdate
    }

    private func showMenu() {
        setPhase(.menu)
        bannerLabel.text = "FIST BUMP\nMANIA"
        bannerLabel.fontColor = Grade.perfect.color
        bannerLabel.alpha = 1
        subLabel.text = "Watch the red fist wind up.\nTap the moment it launches!\nBump at the center line for big points."
        subLabel.alpha = 1
        hintLabel.text = best > 0 ? "BEST: \(best)  •  TAP TO START" : "TAP TO START"
        pulse(hintLabel)
        updateHUD()
    }

    private func startGame() {
        score = 0; combo = 0; bumps = 0; perfectStreak = 0
        health = startHealth
        pendingGameOver = false
        bannerLabel.alpha = 0
        subLabel.alpha = 0
        hintLabel.removeAllActions()
        hintLabel.alpha = 0
        updateHUD()
        beginRound()
    }

    private func beginRound() {
        playerLaunched = false
        botLaunched = false
        playerX = playerRestX
        botX = botRestX
        botFist.colorBlendFactor = 0
        applyPositions()
        timer = Double.random(in: 0.7...1.5)
        windupTime = currentWindup
        setPhase(.waiting)
        updateHUD()
    }

    private func updateHUD() {
        scoreLabel.text = phase == .menu ? "" : "\(score)"
        comboLabel.text = combo > 1 ? "COMBO x\(multiplier)" : ""
        levelLabel.text = phase == .menu ? "" : "LEVEL \(level)"
        let full = String(repeating: "❤️", count: max(health, 0))
        let empty = String(repeating: "🖤", count: max(maxHealth - health, 0))
        heartsLabel.text = phase == .menu ? "" : full + empty
    }

    private var multiplier: Int { 1 + combo / 3 }

    // MARK: - Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        switch phase {
        case .menu:
            startGame()
        case .waiting, .windup, .flying:
            if !playerLaunched {
                playerLaunched = true
                Haptics.light()
            }
        case .gameOver:
            if lastUpdate - phaseEnteredAt > 0.7 { startGame() }
        case .resolved:
            break
        }
    }

    // MARK: - Update loop

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdate == 0 ? 0 : min(currentTime - lastUpdate, 1.0 / 30.0)
        lastUpdate = currentTime
        guard dt > 0 else { return }

        switch phase {
        case .menu, .gameOver:
            break

        case .waiting:
            timer -= dt
            if timer <= 0 && !playerLaunched {
                timer = windupTime
                setPhase(.windup)
            }
            stepFists(dt)

        case .windup:
            timer -= dt
            let p = 1 - CGFloat(max(timer, 0) / windupTime)
            let eased = 1 - (1 - p) * (1 - p)
            botX = botRestX + pullback * eased
            botFist.color = UIColor(red: 1, green: 0.15, blue: 0.1, alpha: 1)
            botFist.colorBlendFactor = 0.55 * p
            botFist.position.y = fistY + CGFloat.random(in: -3...3) * p
            if timer <= 0 {
                botLaunched = true
                botFist.position.y = fistY
                setPhase(.flying)
            }
            stepFists(dt)

        case .flying:
            stepFists(dt)

        case .resolved:
            retract(dt)
            timer -= dt
            if timer <= 0 {
                if pendingGameOver { endGame() } else { beginRound() }
            }
        }
        applyPositionsKeepingShake()
    }

    private func applyPositionsKeepingShake() {
        playerFist.position.x = playerX
        botFist.position.x = botX
        if phase != .windup { botFist.position.y = fistY }
        playerFist.position.y = fistY
    }

    private func stepFists(_ dtSeconds: Double) {
        let dt = CGFloat(dtSeconds)
        if playerLaunched { playerX += flySpeed * dt }
        if botLaunched { botX -= flySpeed * dt }

        let overlap = (playerX + hitRadius) - (botX - hitRadius)
        guard overlap > 0 else { return }

        if playerLaunched && botLaunched {
            // Back both out of overlap so the contact point is accurate.
            playerX -= overlap / 2
            botX += overlap / 2
            resolveBump(contactX: (playerX + botX) / 2)
        } else if playerLaunched {
            playerX -= overlap / 2
            botX += overlap / 2
            resolveTooEarly(contactX: (playerX + botX) / 2)
        } else {
            botX += overlap
            resolveHurt(contactX: playerX + hitRadius)
        }
    }

    private func retract(_ dt: Double) {
        let step = CGFloat(dt) * 1800
        playerX = max(playerRestX, playerX - step)
        botX = min(botRestX, botX + step)
        botFist.colorBlendFactor = max(0, botFist.colorBlendFactor - CGFloat(dt) * 3)
    }

    // MARK: - Outcomes

    private func resolveBump(contactX: CGFloat) {
        let offset = contactX - centerX
        let timingError = abs(offset) * 2 / flySpeed
        let grade = Grade.from(timingError: timingError)

        bumps += 1
        if grade == .weak || grade == .good {
            combo = grade == .weak ? 0 : combo
            perfectStreak = 0
            if grade == .good { combo += 1 }
        } else {
            combo += 1
        }
        if grade == .perfect {
            perfectStreak += 1
            if perfectStreak >= 3 {
                perfectStreak = 0
                if health < maxHealth { health += 1; popup("+❤️", at: CGPoint(x: size.width - 60, y: size.height - 110), color: .red) }
            }
        } else if grade != .great {
            perfectStreak = 0
        }
        let gained = grade.points * multiplier
        score += gained

        var detail = "+\(gained)"
        if grade == .good || grade == .weak {
            detail += offset > 0 ? "  (early)" : "  (late)"
        }
        showImpact(at: CGPoint(x: contactX, y: fistY), grade: grade, detail: detail)
        grade == .perfect ? Haptics.heavy() : Haptics.medium()
        shake(intensity: grade == .perfect ? 12 : 6)
        finishRound(delay: 0.7)
    }

    private func resolveTooEarly(contactX: CGFloat) {
        combo = 0; perfectStreak = 0
        health -= 1
        popup("TOO EARLY!", at: CGPoint(x: size.width / 2, y: fistY + fistSize * 1.2), color: .orange, size: 34)
        sparks(at: CGPoint(x: contactX, y: fistY), color: .orange)
        Haptics.error()
        shake(intensity: 8)
        finishRound(delay: 0.8)
    }

    private func resolveHurt(contactX: CGFloat) {
        combo = 0; perfectStreak = 0
        health -= 1
        popup("OUCH!", at: CGPoint(x: size.width / 2, y: fistY + fistSize * 1.2), color: .red, size: 40)
        sparks(at: CGPoint(x: contactX, y: fistY), color: .red)
        flash(color: .red)
        Haptics.error()
        shake(intensity: 14)
        finishRound(delay: 0.8)
    }

    private func finishRound(delay: TimeInterval) {
        pendingGameOver = health <= 0
        timer = delay
        setPhase(.resolved)
        updateHUD()
    }

    private func endGame() {
        pendingGameOver = false
        if score > best {
            best = score
            UserDefaults.standard.set(best, forKey: "bestScore")
        }
        setPhase(.gameOver)
        bannerLabel.text = "GAME OVER"
        bannerLabel.fontColor = .red
        bannerLabel.alpha = 1
        subLabel.text = "Score: \(score)\nBest: \(best)"
        subLabel.alpha = 1
        hintLabel.text = "TAP TO TRY AGAIN"
        hintLabel.alpha = 1
        pulse(hintLabel)
    }

    // MARK: - Effects

    private func showImpact(at p: CGPoint, grade: Grade, detail: String) {
        let boom = SKLabelNode(text: "💥")
        boom.fontSize = fistSize * (grade == .perfect ? 1.6 : 1.1)
        boom.verticalAlignmentMode = .center
        boom.position = p
        boom.zPosition = 10
        boom.setScale(0.3)
        world.addChild(boom)
        boom.run(.sequence([
            .scale(to: 1.0, duration: 0.1),
            .wait(forDuration: 0.1),
            .group([.fadeOut(withDuration: 0.25), .scale(to: 1.3, duration: 0.25)]),
            .removeFromParent(),
        ]))
        sparks(at: p, color: grade.color)
        popup(grade.title, at: CGPoint(x: size.width / 2, y: p.y + fistSize * 1.2), color: grade.color, size: grade == .perfect ? 46 : 38)
        popup(detail, at: CGPoint(x: size.width / 2, y: p.y + fistSize * 0.75), color: .white, size: 20)
    }

    private func popup(_ text: String, at p: CGPoint, color: UIColor, size fs: CGFloat = 24) {
        let l = SKLabelNode(text: text)
        l.fontName = fontName
        l.fontSize = fs
        l.fontColor = color
        l.position = p
        l.zPosition = 40
        world.addChild(l)
        l.run(.sequence([
            .group([.moveBy(x: 0, y: 30, duration: 0.8), .sequence([.wait(forDuration: 0.5), .fadeOut(withDuration: 0.3)])]),
            .removeFromParent(),
        ]))
    }

    private func sparks(at p: CGPoint, color: UIColor) {
        for i in 0..<14 {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 3...6))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = p
            dot.zPosition = 9
            world.addChild(dot)
            let angle = CGFloat(i) / 14 * 2 * .pi + CGFloat.random(in: -0.2...0.2)
            let dist = CGFloat.random(in: 50...120)
            dot.run(.sequence([
                .group([
                    .moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.45),
                    .fadeOut(withDuration: 0.45),
                    .scale(to: 0.2, duration: 0.45),
                ]),
                .removeFromParent(),
            ]))
        }
    }

    private func flash(color: UIColor) {
        let f = SKSpriteNode(color: color, size: size)
        f.anchorPoint = .zero
        f.alpha = 0.35
        f.zPosition = 50
        addChild(f)
        f.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
    }

    private func shake(intensity: CGFloat) {
        world.removeAction(forKey: "shake")
        var actions: [SKAction] = []
        for i in 0..<6 {
            let m = intensity * (1 - CGFloat(i) / 6)
            actions.append(.moveBy(x: CGFloat.random(in: -m...m), y: CGFloat.random(in: -m...m), duration: 0.03))
        }
        actions.append(.move(to: .zero, duration: 0.03))
        world.run(.sequence(actions), withKey: "shake")
    }

    private func pulse(_ node: SKNode) {
        node.removeAllActions()
        node.alpha = 1
        node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6)])))
    }
}

// MARK: - Haptics

enum Haptics {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func heavy() { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}
