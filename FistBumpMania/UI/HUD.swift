import SpriteKit
import UIKit

struct HUDModel {
    var visible = true
    var teaching = false   // only the menu button
    var score = 0
    var combo = 0
    var multiplier = 1
    var level = 1
    var health = 3
    var showHealth = true
    var powerups: [(Powerup, Int?)] = []
    var feverLeft = 0
    var feverMeter = 0
    var bossName: String?
    var bossFraction: CGFloat = 1
    var duel: (you: Int, bot: Int)?
}

/// Score, hearts, combo, level, powerup strip, boss bar, duel score, and the menu button.
final class HUD: SKNode {
    static let menuButtonName = "menuButton"

    private let score = SKLabelNode()
    private let combo = SKLabelNode()
    private let level = SKLabelNode()
    private let hearts = SKLabelNode()
    private let power = SKLabelNode()
    private let bossName = SKLabelNode()
    private let duel = SKLabelNode()
    private let barBack = SKSpriteNode()
    private let barFill = SKSpriteNode()
    private let menuButton = SKNode()
    private var barWidth: CGFloat = 200

    override init() {
        super.init()
        zPosition = 20
        for (label, size, align) in [
            (score, 34, SKLabelHorizontalAlignmentMode.left),
            (combo, 22, .left),
            (level, 22, .right),
            (hearts, 26, .right),
            (power, 24, .center),
            (bossName, 20, .center),
            (duel, 30, .center),
        ] as [(SKLabelNode, CGFloat, SKLabelHorizontalAlignmentMode)] {
            label.fontName = gameFont
            label.fontSize = size
            label.horizontalAlignmentMode = align
            label.verticalAlignmentMode = .top
            addChild(label)
        }
        score.fontColor = .white
        combo.fontColor = Grade.perfect.color
        level.fontColor = UIColor(white: 1, alpha: 0.7)
        bossName.fontColor = UIColor(red: 1, green: 0.5, blue: 0.4, alpha: 1)
        duel.fontColor = .white

        barBack.color = UIColor(white: 1, alpha: 0.15)
        barBack.anchorPoint = CGPoint(x: 0, y: 0.5)
        barFill.color = UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1)
        barFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        barFill.zPosition = 1
        addChild(barBack)
        addChild(barFill)

        let plate = SKShapeNode(rectOf: CGSize(width: 130, height: 40), cornerRadius: 20)
        plate.fillColor = UIColor(white: 1, alpha: 0.12)
        plate.strokeColor = UIColor(white: 1, alpha: 0.3)
        plate.name = HUD.menuButtonName
        let label = SKLabelNode(text: "✕  MENU")
        label.fontName = gameFont
        label.fontSize = 16
        label.fontColor = UIColor(white: 1, alpha: 0.8)
        label.verticalAlignmentMode = .center
        label.name = HUD.menuButtonName
        menuButton.addChild(plate)
        menuButton.addChild(label)
        menuButton.name = HUD.menuButtonName
        addChild(menuButton)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    func layout(size: CGSize, top: CGFloat) {
        let side: CGFloat = 20
        score.position = CGPoint(x: side, y: size.height - top)
        combo.position = CGPoint(x: side, y: size.height - top - 40)
        hearts.position = CGPoint(x: size.width - side, y: size.height - top)
        level.position = CGPoint(x: size.width - side, y: size.height - top - 36)
        power.position = CGPoint(x: size.width / 2, y: size.height - top - 68)
        barWidth = min(size.width - 80, 260)
        bossName.position = CGPoint(x: size.width / 2, y: size.height - top - 112)
        barBack.position = CGPoint(x: (size.width - barWidth) / 2, y: size.height - top - 146)
        barBack.size = CGSize(width: barWidth, height: 12)
        barFill.position = barBack.position
        duel.position = CGPoint(x: size.width / 2, y: size.height - top - 4)
        menuButton.position = CGPoint(x: size.width / 2, y: 56)
    }

    func refresh(_ m: HUDModel) {
        isHidden = !m.visible
        for l in [score, combo, level, hearts, power, bossName, duel] { l.isHidden = m.teaching }
        score.text = "\(m.score)"
        combo.text = m.combo > 1 ? "COMBO x\(m.multiplier)" : ""
        level.text = m.duel == nil ? "LEVEL \(m.level)" : ""
        if m.showHealth {
            let full = String(repeating: "❤️", count: max(m.health, 0))
            let empty = String(repeating: "🖤", count: max(GameState.maxHealth - m.health, 0))
            hearts.text = full + empty
        } else {
            hearts.text = ""
        }
        var strip = m.powerups.map { p, n in n.map { "\(p.emoji)\($0)" } ?? p.emoji }
        if m.feverLeft > 0 {
            strip.insert("🔥FEVER \(m.feverLeft)", at: 0)
        } else if m.feverMeter >= GameState.feverHits / 2 {
            strip.insert("🔥\(m.feverMeter)/\(GameState.feverHits)", at: 0)
        }
        power.text = strip.joined(separator: "  ")
        if let name = m.bossName {
            bossName.text = name
            barBack.isHidden = false
            barFill.isHidden = false
            barFill.size = CGSize(width: max(barWidth * m.bossFraction, 0), height: 12)
        } else {
            bossName.text = ""
            barBack.isHidden = true
            barFill.isHidden = true
        }
        if let d = m.duel {
            duel.text = "YOU \(d.you) – \(d.bot) BOT"
            score.text = ""
        } else {
            duel.text = ""
        }
    }
}
