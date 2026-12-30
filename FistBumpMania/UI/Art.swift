import SpriteKit
import UIKit

/// Central place for all game art. The images are drawn by the scripts in `art/`
/// (see ART.md) and stored in Assets.xcassets.
enum Art {
    static let ink = UIColor(red: 0.165, green: 0.08, blue: 0.25, alpha: 1)
    static let panel = UIColor(red: 0.23, green: 0.15, blue: 0.58, alpha: 1)
    static let panelOn = UIColor(red: 0.45, green: 0.32, blue: 0.95, alpha: 1)

    // MARK: - Fists

    /// The player's expression.
    enum Mood: String, CaseIterable { case calm, punch, win, hurt }
    /// An opponent's expression.
    enum FoeMood: String, CaseIterable { case calm, mad, hurt }

    static let foes = ["roy", "tina", "sam", "bruno", "niko", "max", "fay", "champ"]

    static func playerFist(_ skin: Skin, _ mood: Mood = .calm) -> SKTexture { image("fist_\(skin.rawValue)_\(mood.rawValue)") }
    static var frozenFist: SKTexture { image("fist_frozen") }

    static func foe(_ name: String, _ mood: FoeMood = .calm) -> SKTexture { image("foe_\(name)_\(mood.rawValue)") }

    /// The opponent for a round. Spiked and icy fists have their own look.
    static func foe(_ profile: BotProfile, hazard: Hazard?, mood: FoeMood) -> SKTexture {
        switch hazard {
        case .spike: return image("foe_spike")
        case .ice: return image("foe_icy")
        default: return foe(profile.art, mood)
        }
    }

    // Fist images are 240x222 units, with room for hats. The knuckles end 68 units in front of the
    // anchor, which is `0.4 * fistSize` on screen: exactly where the game says a fist ends.
    private static let unitsPerFist: CGFloat = 170

    static func fistSize(_ size: CGFloat) -> CGSize {
        CGSize(width: size * 240 / unitsPerFist, height: size * 222 / unitsPerFist)
    }

    /// Puts the anchor in the middle of the fist itself, ignoring hats.
    static func anchorFist(_ s: SKSpriteNode, facingLeft: Bool) {
        s.anchorPoint = CGPoint(x: facingLeft ? 1 - 155.0 / 240 : 155.0 / 240, y: 1 - 139.0 / 222)
    }

    /// From the middle of the fist to just above its hat.
    static func headroom(_ size: CGFloat, hat: Bool) -> CGFloat { size * (hat ? 140 : 108) / unitsPerFist }

    // MARK: - Images

    private static var cache: [String: SKTexture] = [:]

    static func image(_ name: String) -> SKTexture {
        if let t = cache[name] { return t }
        let t = SKTexture(imageNamed: name)
        cache[name] = t
        return t
    }

    /// A square icon.
    static func icon(_ name: String, size: CGFloat) -> SKSpriteNode {
        SKSpriteNode(texture: image(name), size: CGSize(width: size, height: size))
    }

    /// Loads everything a game needs up front, so no image is read mid-punch.
    static func preload(skin: Skin) {
        var all = Mood.allCases.map { playerFist(skin, $0) } + [frozenFist, image("foe_spike"), image("foe_icy"), image("boom"), image("glow")]
        for f in foes { all += FoeMood.allCases.map { foe(f, $0) } }
        SKTexture.preload(all) {}
    }

    // MARK: - Background

    enum Theme: String {
        case purple, boss, duel, daily

        var colors: (UIColor, UIColor) {
            func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor { UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1) }
            switch self {
            case .purple: return (rgb(80, 55, 196), rgb(92, 67, 214))
            case .boss: return (rgb(45, 46, 122), rgb(55, 57, 144))
            case .duel: return (rgb(118, 44, 104), rgb(134, 54, 119))
            case .daily: return (rgb(36, 92, 172), rgb(45, 106, 192))
            }
        }
    }

    /// Comic-book rays from the middle of the play area.
    static func background(size: CGSize, theme: Theme = .purple) -> SKTexture {
        let s = CGSize(width: max(size.width, 1), height: max(size.height, 1))
        let key = "bg_\(theme.rawValue)_\(Int(s.width))x\(Int(s.height))"
        if let t = cache[key] { return t }
        let (base, ray) = theme.colors
        let img = UIGraphicsImageRenderer(size: s).image { ctx in
            base.setFill()
            ctx.fill(CGRect(origin: .zero, size: s))
            ray.setFill()
            let c = CGPoint(x: s.width / 2, y: s.height * 0.54)
            let reach = s.width + s.height
            for i in 0..<12 {
                let a = CGFloat(i) * .pi / 6 + 0.13, b = a + .pi / 12
                let p = UIBezierPath()
                p.move(to: c)
                p.addLine(to: CGPoint(x: c.x + reach * cos(a), y: c.y + reach * sin(a)))
                p.addLine(to: CGPoint(x: c.x + reach * cos(b), y: c.y + reach * sin(b)))
                p.close()
                p.fill()
            }
            // A darker floor, so the bottom button stands out.
            UIColor(white: 0, alpha: 0.16).setFill()
            UIBezierPath(ovalIn: CGRect(x: -s.width * 0.35, y: s.height * 0.86, width: s.width * 1.7, height: s.height * 0.4)).fill()
        }
        let t = SKTexture(image: img)
        cache[key] = t
        return t
    }

    /// Rounded box with a thick outline and a drop shadow, drawn inside `size`.
    static func box(size: CGSize, on: Bool = false, name: String? = nil) -> SKNode {
        let node = SKNode()
        node.name = name
        let inner = CGSize(width: size.width - 4, height: size.height - 7)
        for shadow in [true, false] {
            let b = SKShapeNode(rectOf: inner, cornerRadius: min(18, inner.height / 2))
            b.position.y = shadow ? -1.5 : 1.5
            b.fillColor = shadow ? ink : on ? panelOn : panel
            b.strokeColor = ink
            b.lineWidth = 3
            b.name = name
            b.zPosition = shadow ? 0 : 0.1
            node.addChild(b)
        }
        return node
    }
}
