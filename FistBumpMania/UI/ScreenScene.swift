import SpriteKit
import UIKit

/// Space to leave at the top for the status bar / Dynamic Island.
func topInset(view: SKView?, size: CGSize) -> CGFloat {
    // Phones with a home button (iPhone SE) are short and have no notch.
    max(view?.safeAreaInsets.top ?? 0, size.height < 700 ? 20 : 47)
}

/// Base for the non-gameplay screens: rebuilds itself on size changes and
/// turns taps on named nodes into `tapped(_:)`.
class ScreenScene: SKScene {
    /// Shows another scene. Replaced in tests.
    lazy var navigate: (SKScene) -> Void = { [weak self] next in
        self?.view?.presentScene(next, transition: .fade(withDuration: 0.25))
    }

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.07, green: 0.08, blue: 0.16, alpha: 1)
        rebuild()
        Audio.music(.menu)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        if view != nil { rebuild() }
    }

    final func rebuild() {
        removeAllChildren()
        guard size.width > 0 else { return }
        let bg = SKSpriteNode(texture: Art.background(size: size))
        bg.anchorPoint = .zero
        bg.size = size
        bg.zPosition = -10
        addChild(bg)
        build()
    }

    /// Subclasses add their content here.
    func build() {}
    /// Subclasses react to a tapped node name here.
    func tapped(_ name: String) {}

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = touches.first { tap(at: t.location(in: self)) }
    }

    func tap(at p: CGPoint) {
        guard let name = nodes(at: p).lazy.compactMap(\.name).first else { return }
        tapped(name)
    }

    // MARK: - Building blocks

    @discardableResult
    func label(_ text: String, size fontSize: CGFloat, color: UIColor = .white, at p: CGPoint,
               align: SKLabelHorizontalAlignmentMode = .center, name: String? = nil, in parent: SKNode? = nil) -> SKLabelNode {
        let l = SKLabelNode(text: text)
        l.fontName = gameFont
        l.fontSize = fontSize
        l.fontColor = color
        l.horizontalAlignmentMode = align
        l.verticalAlignmentMode = .center
        l.position = p
        l.name = name
        (parent ?? self).addChild(l)
        return l
    }

    /// Rounded panel. Give it a name to make it tappable; its contents need the same name (or none).
    @discardableResult
    func panel(size s: CGSize, at p: CGPoint, name: String? = nil, highlighted: Bool = false) -> SKNode {
        let node = SKNode()
        node.position = p
        node.name = name
        let box = SKShapeNode(rectOf: s, cornerRadius: min(22, s.height / 2))
        box.fillColor = UIColor(white: 1, alpha: highlighted ? 0.2 : 0.10)
        box.strokeColor = highlighted ? Grade.perfect.color : UIColor(white: 1, alpha: 0.3)
        box.lineWidth = 2
        box.name = name
        node.addChild(box)
        addChild(node)
        return node
    }

    func button(_ text: String, name: String, width: CGFloat, at p: CGPoint) {
        let node = panel(size: CGSize(width: width, height: 46), at: p, name: name)
        label(text, size: 17, at: .zero, name: name, in: node)
    }
}
