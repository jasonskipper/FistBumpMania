import SpriteKit
import UIKit

/// Mode-select screen.
final class MenuScene: SKScene {

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.07, green: 0.08, blue: 0.16, alpha: 1)
        build()
        #if DEBUG
        // Test hook: `-mode boss` jumps straight into a mode.
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-mode"), i + 1 < args.count, let m = GameMode(rawValue: args[i + 1]) {
            run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.start(m) }]))
        }
        #endif
    }

    override func didChangeSize(_ oldSize: CGSize) {
        if view != nil { build() }
    }

    private func build() {
        removeAllChildren()
        guard size.width > 0 else { return }

        let bg = SKSpriteNode(texture: Art.background(size: size))
        bg.anchorPoint = .zero
        bg.size = size
        bg.zPosition = -10
        addChild(bg)

        let top = max(view?.safeAreaInsets.top ?? 0, 47)
        let title = SKLabelNode(text: "FIST BUMP")
        title.fontName = gameFont
        title.fontSize = 46
        title.fontColor = Grade.perfect.color
        title.position = CGPoint(x: size.width / 2, y: size.height - top - 70)
        addChild(title)
        let title2 = SKLabelNode(text: "MANIA")
        title2.fontName = gameFont
        title2.fontSize = 46
        title2.fontColor = Grade.perfect.color
        title2.position = CGPoint(x: size.width / 2, y: size.height - top - 118)
        addChild(title2)
        for (e, x) in [("🤜", 0.14), ("🤛", 0.86)] {
            let l = SKLabelNode(text: e)
            l.fontSize = 48
            l.position = CGPoint(x: size.width * x, y: size.height - top - 110)
            addChild(l)
        }

        let cardW = min(size.width - 48, 360)
        let cardH: CGFloat = 88
        var y = size.height - top - 220
        for mode in GameMode.allCases {
            let card = SKNode()
            card.name = "mode_\(mode.rawValue)"
            card.position = CGPoint(x: size.width / 2, y: y)
            let box = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 22)
            box.fillColor = UIColor(white: 1, alpha: 0.10)
            box.strokeColor = UIColor(white: 1, alpha: 0.3)
            box.lineWidth = 2
            box.name = card.name
            card.addChild(box)

            let e = SKLabelNode(text: mode.emoji)
            e.fontSize = 34
            e.verticalAlignmentMode = .center
            e.position = CGPoint(x: -cardW / 2 + 36, y: 0)
            e.name = card.name
            card.addChild(e)

            let t = SKLabelNode(text: mode.title)
            t.fontName = gameFont
            t.fontSize = 22
            t.horizontalAlignmentMode = .left
            t.verticalAlignmentMode = .center
            t.position = CGPoint(x: -cardW / 2 + 70, y: 18)
            t.name = card.name
            card.addChild(t)

            let s = SKLabelNode(text: mode.subtitle)
            s.fontName = gameFont
            s.fontSize = 13
            s.fontColor = UIColor(white: 1, alpha: 0.65)
            s.horizontalAlignmentMode = .left
            s.verticalAlignmentMode = .center
            s.position = CGPoint(x: -cardW / 2 + 70, y: -4)
            s.name = card.name
            card.addChild(s)

            let b = Store.best(mode)
            let best = SKLabelNode(text: b > 0 ? "BEST \(b)" : "NEW")
            best.fontName = gameFont
            best.fontSize = 13
            best.fontColor = Grade.perfect.color
            best.horizontalAlignmentMode = .left
            best.verticalAlignmentMode = .center
            best.position = CGPoint(x: -cardW / 2 + 70, y: -24)
            best.name = card.name
            card.addChild(best)

            addChild(card)
            y -= cardH + 14
        }

        let haptics = SKLabelNode(text: "HAPTICS: \(Store.hapticsOn ? "ON" : "OFF")")
        haptics.fontName = gameFont
        haptics.fontSize = 18
        haptics.fontColor = UIColor(white: 1, alpha: 0.7)
        haptics.position = CGPoint(x: size.width / 2, y: 50)
        haptics.name = "haptics"
        addChild(haptics)

        let info = Bundle.main.infoDictionary
        let version = SKLabelNode(text: "v\(info?["CFBundleShortVersionString"] as? String ?? "?")")
        version.fontName = gameFont
        version.fontSize = 12
        version.fontColor = UIColor(white: 1, alpha: 0.45)
        version.position = CGPoint(x: size.width / 2, y: 28)
        addChild(version)
    }

    private func buttonName(at p: CGPoint) -> String? {
        for node in nodes(at: p) {
            if let n = node.name { return n }
        }
        return nil
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first, let name = buttonName(at: t.location(in: self)) else { return }
        if name == "haptics" {
            Store.hapticsOn.toggle()
            Haptics.light()
            build()
        } else if name.hasPrefix("mode_"), let m = GameMode(rawValue: String(name.dropFirst(5))) {
            start(m)
        }
    }

    private func start(_ mode: GameMode) {
        Haptics.medium()
        view?.presentScene(GameScene(size: size, mode: mode), transition: .push(with: .left, duration: 0.3))
    }
}
