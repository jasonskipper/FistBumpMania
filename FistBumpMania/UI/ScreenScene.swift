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
        let l = SKLabelNode()
        l.horizontalAlignmentMode = align
        l.verticalAlignmentMode = .center
        l.setCentered(text, size: fontSize, color: color)
        l.position = p
        l.name = name
        l.zPosition = 1
        (parent ?? self).addChild(l)
        return l
    }

    /// Rounded panel. Give it a name to make it tappable; its contents need the same name (or none).
    @discardableResult
    func panel(size s: CGSize, at p: CGPoint, name: String? = nil, highlighted: Bool = false) -> SKNode {
        let node = Art.box(size: s, on: highlighted, name: name)
        node.position = p
        addChild(node)
        return node
    }

    func button(_ text: String, icon: String? = nil, name: String, width: CGFloat, at p: CGPoint) {
        let node = panel(size: CGSize(width: width, height: 48), at: p, name: name)
        let content = IconText(text, icon: icon, size: 19, color: .white)
        content.position.y = 1
        content.zPosition = 1
        node.addChild(content)
    }
}
