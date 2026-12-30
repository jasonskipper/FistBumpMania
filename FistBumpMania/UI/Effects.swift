import SpriteKit
import UIKit

enum Haptics {
    static func light() { if Store.hapticsOn { UIImpactFeedbackGenerator(style: .light).impactOccurred() } }
    static func medium() { if Store.hapticsOn { UIImpactFeedbackGenerator(style: .medium).impactOccurred() } }
    static func heavy() { if Store.hapticsOn { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() } }
    static func error() { if Store.hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.error) } }
    static func success() { if Store.hapticsOn { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
}

let gameFont = "LilitaOne"

/// The visible picture of outlined text. Its own type, not a name, so it never gets in the way of taps.
final class OutlinedText: SKSpriteNode {
    fileprivate var key = ""

    /// Draws the text with a thick, round-cornered outline. `SKLabelNode` can stroke text too,
    /// but it leaves spikes on sharp letters and moves the stroked copy out of line.
    fileprivate func draw(_ text: String, attributes: [NSAttributedString.Key: Any], color: UIColor, fontSize: CGFloat, maxWidth: CGFloat) {
        let newKey = "\(text)|\(fontSize)|\(maxWidth)|\(color)"
        guard newKey != key else { return }
        key = newKey
        var stroke = attributes, fill = attributes
        stroke[.strokeColor] = Art.ink
        stroke[.foregroundColor] = Art.ink
        stroke[.strokeWidth] = -20
        fill[.foregroundColor] = color
        let options: NSStringDrawingOptions = [.usesLineFragmentOrigin, .usesFontLeading]
        let limit = CGSize(width: maxWidth > 0 ? maxWidth : 10_000, height: 10_000)
        let bounds = (text as NSString).boundingRect(with: limit, options: options, attributes: attributes, context: nil)
        let pad = ceil(fontSize * 0.14)
        let box = CGRect(x: pad, y: pad, width: ceil(bounds.width) + 1, height: ceil(bounds.height))
        let image = UIGraphicsImageRenderer(size: CGSize(width: box.maxX + pad, height: box.maxY + pad)).image { ctx in
            ctx.cgContext.setLineJoin(.round)
            (text as NSString).draw(with: box, options: options, attributes: stroke, context: nil)
            (text as NSString).draw(with: box, options: options, attributes: fill, context: nil)
        }
        texture = SKTexture(image: image)
        size = image.size
    }
}

extension SKLabelNode {
    /// Multi-line text with every line centered (plain `text` left-aligns the lines).
    /// Anything but small print gets a thick outline, so it reads on any background.
    func setCentered(_ text: String, size: CGFloat, color: UIColor) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let base: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: gameFont, size: size) ?? .boldSystemFont(ofSize: size),
            .paragraphStyle: style,
        ]
        let outlined = size >= 17 && !text.isEmpty
        // Outlined text is a picture; the label itself is then invisible and only decides where it goes.
        attributedText = NSAttributedString(string: text, attributes: base.merging([.foregroundColor: outlined ? .clear : color]) { $1 })

        let old = children.lazy.compactMap { $0 as? OutlinedText }.first
        guard outlined else { old?.removeFromParent(); return }
        let picture = old ?? OutlinedText()
        if old == nil { addChild(picture) }
        picture.draw(text, attributes: base, color: color, fontSize: size, maxWidth: preferredMaxLayoutWidth)
        // The frame is measured at normal scale, because banners change text mid-animation.
        let scale = (xScale, yScale)
        setScale(1)
        picture.position = CGPoint(x: frame.midX - position.x, y: frame.midY - position.y)
        (xScale, yScale) = scale
    }
}

/// An icon followed by text, centered as a pair.
final class IconText: SKNode {
    init(_ text: String, icon: String?, size: CGFloat, color: UIColor) {
        super.init()
        let l = SKLabelNode()
        l.verticalAlignmentMode = .center
        l.setCentered(text, size: size, color: color)
        addChild(l)
        // Measured from the text itself: a label's frame also depends on its alignment.
        let font = UIFont(name: gameFont, size: size) ?? .boldSystemFont(ofSize: size)
        let width = ceil((text as NSString).size(withAttributes: [.font: font]).width)
        let gap = text.isEmpty ? 0 : size * 0.2, side = icon == nil ? 0 : size * 1.15
        let total = side + (icon == nil ? 0 : gap) + width
        if let icon {
            let i = Art.icon(icon, size: side)
            i.position.x = -total / 2 + side / 2
            addChild(i)
        }
        l.position.x = total / 2 - width / 2
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }
}

/// Visual effects drawn into the game world: popups, sparks, flashes, screen shake.
final class Effects {
    /// The player asked for less motion, here or in the iPhone's settings.
    static var calm: Bool { Store.reduceEffects || UIAccessibility.isReduceMotionEnabled }

    private unowned let scene: SKScene
    private unowned let world: SKNode

    init(scene: SKScene, world: SKNode) {
        self.scene = scene
        self.world = world
    }

    func popup(_ text: String, icon: String? = nil, at p: CGPoint, color: UIColor, size: CGFloat = 24, life: TimeInterval = 0.8) {
        let l = IconText(text, icon: icon, size: size, color: color)
        l.position = CGPoint(x: p.x, y: p.y + size * 0.35)
        l.zPosition = 40
        world.addChild(l)
        l.run(.sequence([
            .group([.moveBy(x: 0, y: 30, duration: life),
                    .sequence([.wait(forDuration: life * 0.6), .fadeOut(withDuration: life * 0.4)])]),
            .removeFromParent(),
        ]))
    }

    func boom(at p: CGPoint, size: CGFloat) {
        let b = Art.icon("boom", size: size * 2)
        b.position = p
        b.zRotation = .random(in: -0.4...0.4)
        b.zPosition = 4.5   // behind the fists, so their faces show
        b.setScale(0.3)
        world.addChild(b)
        b.run(.sequence([
            .scale(to: 1.0, duration: 0.1),
            .wait(forDuration: 0.1),
            .group([.fadeOut(withDuration: 0.25), .scale(to: 1.3, duration: 0.25)]),
            .removeFromParent(),
        ]))
    }

    func sparks(at p: CGPoint, color: UIColor, count: Int = 14) {
        for i in 0..<count {
            let dot = SKShapeNode(circleOfRadius: CGFloat.random(in: 3...6))
            dot.fillColor = color
            dot.strokeColor = .clear
            dot.position = p
            dot.zPosition = 9
            world.addChild(dot)
            let angle = CGFloat(i) / CGFloat(count) * 2 * .pi + CGFloat.random(in: -0.2...0.2)
            let dist = CGFloat.random(in: 50...120)
            dot.run(.sequence([
                .group([.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.45),
                        .fadeOut(withDuration: 0.45),
                        .scale(to: 0.2, duration: 0.45)]),
                .removeFromParent(),
            ]))
        }
    }

    /// One streak of wind drifting up (1) or down (-1).
    func gust(direction: CGFloat) {
        guard !Effects.calm else { return }
        let l = SKSpriteNode(color: .white, size: CGSize(width: 2.5, height: .random(in: 28...70)))
        l.alpha = 0.4
        l.zPosition = 3
        l.position = CGPoint(x: .random(in: 0...scene.size.width),
                             y: scene.size.height * (direction > 0 ? .random(in: 0.2...0.5) : .random(in: 0.45...0.75)))
        world.addChild(l)
        l.run(.sequence([.group([.moveBy(x: 0, y: direction * 170, duration: 0.7), .fadeOut(withDuration: 0.7)]),
                         .removeFromParent()]))
    }

    /// Expanding ring.
    func shockwave(at p: CGPoint, color: UIColor, size: CGFloat) {
        guard !Effects.calm else { return }
        let ring = SKShapeNode(circleOfRadius: size)
        ring.strokeColor = color
        ring.lineWidth = 7
        ring.position = p
        ring.zPosition = 4.4
        ring.setScale(0.2)
        world.addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 1.5, duration: 0.4), .fadeOut(withDuration: 0.4)]),
            .removeFromParent(),
        ]))
    }

    /// Spinning streaks thrown out of a strong hit.
    func shards(at p: CGPoint, color: UIColor, count: Int) {
        guard !Effects.calm else { return }
        for _ in 0..<count {
            let shard = SKSpriteNode(color: color, size: CGSize(width: CGFloat.random(in: 12...26), height: 4))
            let angle = CGFloat.random(in: 0...(2 * .pi))
            let dist = CGFloat.random(in: 110...210)
            shard.position = p
            shard.zRotation = angle
            shard.zPosition = 9
            world.addChild(shard)
            let fly = SKAction.moveBy(x: cos(angle) * dist, y: sin(angle) * dist, duration: 0.55)
            fly.timingMode = .easeOut
            shard.run(.sequence([
                .group([fly, .rotate(byAngle: .random(in: -3...3), duration: 0.55), .fadeOut(withDuration: 0.55)]),
                .removeFromParent(),
            ]))
        }
    }

    func flash(color: UIColor) {
        guard !Effects.calm else { return }
        let f = SKSpriteNode(color: color, size: scene.size)
        f.anchorPoint = .zero
        f.alpha = 0.35
        f.zPosition = 50
        scene.addChild(f)
        f.run(.sequence([.fadeOut(withDuration: 0.3), .removeFromParent()]))
    }

    func shake(intensity: CGFloat) {
        guard !Effects.calm else { return }
        world.removeAction(forKey: "shake")
        var actions: [SKAction] = []
        for i in 0..<6 {
            let m = intensity * (1 - CGFloat(i) / 6)
            actions.append(.moveBy(x: CGFloat.random(in: -m...m), y: CGFloat.random(in: -m...m), duration: 0.03))
        }
        actions.append(.move(to: .zero, duration: 0.03))
        world.run(.sequence(actions), withKey: "shake")
    }

    static func pulse(_ node: SKNode) {
        node.removeAllActions()
        node.alpha = 1
        node.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.6), .fadeAlpha(to: 1, duration: 0.6)])))
    }
}
