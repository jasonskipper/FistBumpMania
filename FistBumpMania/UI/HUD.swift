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
    private let hearts = SKNode()
    private let power = SKNode()
    private var powerKey = ""
    private let bossName = SKLabelNode()
    private let duel = SKLabelNode()
    private let barBack = SKSpriteNode()
    private let barFill = SKSpriteNode()
    private let menuButton = SKNode()
    private var barWidth: CGFloat = 200

    override init() {
        super.init()
        zPosition = 20
        for (label, align) in [(score, .left), (combo, .left), (level, .right), (bossName, .center), (duel, .center)]
            as [(SKLabelNode, SKLabelHorizontalAlignmentMode)] {
            label.horizontalAlignmentMode = align
            label.verticalAlignmentMode = .top
            addChild(label)
        }
        for i in 0..<GameState.maxHealth {
            let h = Art.icon("heart", size: 28)
            h.position = CGPoint(x: -CGFloat(GameState.maxHealth - 1 - i) * 27 - 14, y: -14)
            hearts.addChild(h)
        }
        addChild(hearts)
        addChild(power)

        barBack.color = Art.ink
        barBack.anchorPoint = CGPoint(x: 0, y: 0.5)
        barFill.color = UIColor(red: 1, green: 0.3, blue: 0.3, alpha: 1)
        barFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        barFill.zPosition = 1
        addChild(barBack)
        addChild(barFill)

        menuButton.addChild(Art.box(size: CGSize(width: 124, height: 46), name: HUD.menuButtonName))
        let label = SKLabelNode()
        label.verticalAlignmentMode = .center
        label.setCentered("MENU", size: 19, color: .white)
        label.position.y = 1
        label.zPosition = 1
        label.name = HUD.menuButtonName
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
        barBack.size = CGSize(width: barWidth, height: 16)
        barFill.position = CGPoint(x: barBack.position.x + 3, y: barBack.position.y)
        duel.position = CGPoint(x: size.width / 2, y: size.height - top - 4)
        menuButton.position = CGPoint(x: size.width / 2, y: 56)
    }

    func refresh(_ m: HUDModel) {
        isHidden = !m.visible
        for l in [score, combo, level, hearts, power, bossName, duel] as [SKNode] { l.isHidden = m.teaching }
        score.setCentered(m.duel == nil ? "\(m.score)" : "", size: 36, color: .white)
        combo.setCentered(m.combo > 1 ? "COMBO x\(m.multiplier)" : "", size: 22, color: Grade.perfect.color)
        level.setCentered(m.duel == nil ? "LEVEL \(m.level)" : "", size: 20, color: .white)
        hearts.alpha = m.showHealth ? 1 : 0
        for (i, h) in hearts.children.enumerated() {
            (h as? SKSpriteNode)?.texture = Art.image(i < m.health ? "heart" : "heart_empty")
        }
        refreshPowerups(m)
        bossName.setCentered(m.bossName ?? "", size: 21, color: .white)
        barBack.isHidden = m.bossName == nil
        barFill.isHidden = m.bossName == nil
        barFill.size = CGSize(width: max((barWidth - 6) * m.bossFraction, 0), height: 10)
        var duelText = ""
        if let d = m.duel { duelText = "YOU \(d.you) - \(d.bot) BOT" }
        duel.setCentered(duelText, size: 30, color: .white)
    }

    /// Icons with the rounds they have left, centered in a row.
    private func refreshPowerups(_ m: HUDModel) {
        var items: [(icon: String, text: String)] = []
        for (p, n) in m.powerups {
            var text = ""
            if let n { text = "\(n)" }
            items.append((icon: p.icon, text: text))
        }
        if m.feverLeft > 0 {
            items.insert((icon: "flame", text: "FEVER \(m.feverLeft)"), at: 0)
        } else if m.feverMeter >= GameState.feverHits / 2 {
            items.insert((icon: "flame", text: "\(m.feverMeter)/\(GameState.feverHits)"), at: 0)
        }
        let key = items.map { $0.icon + $0.text }.joined(separator: "|")
        guard key != powerKey else { return }
        powerKey = key
        power.removeAllChildren()
        let nodes = items.map { IconText($0.text, icon: $0.icon, size: 22, color: .white) }
        let widths = nodes.map { $0.calculateAccumulatedFrame().width }
        let gaps = 14 * CGFloat(max(nodes.count - 1, 0))
        let total: CGFloat = widths.reduce(0, +) + gaps
        var x: CGFloat = -total / 2
        for (n, w) in zip(nodes, widths) {
            n.position = CGPoint(x: x + w / 2, y: -12)
            power.addChild(n)
            x += w + 14
        }
    }
}
