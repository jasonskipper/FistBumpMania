import SpriteKit
import UIKit

/// Central place for all game art.
/// If an image with the expected name exists in Assets.xcassets it is used;
/// otherwise a placeholder (emoji / gradient) is drawn so the game always runs.
/// See ART.md for the list of names and sizes.
enum Art {
    enum Side { case player, bot }

    static func fist(_ side: Side) -> SKTexture {
        let name = side == .player ? "fist_player" : "fist_bot"
        if let img = UIImage(named: name) { return SKTexture(image: img) }
        return emoji(side == .player ? "🤜" : "🤛", points: 200)
    }

    /// The player's fist, recolored for a skin.
    static func playerFist(_ skin: Skin) -> SKTexture {
        guard let tint = skin.tint else { return fist(.player) }
        return recolored(.player, tint: tint, depth: skin.depth, shiny: skin.isShiny, key: "player-\(skin)")
    }

    /// The bot's fist, recolored for a hazard.
    static func botFist(_ hazard: Hazard?) -> SKTexture {
        guard let hazard, let tint = hazard.tint else { return fist(.bot) }
        return recolored(.bot, tint: tint, depth: hazard == .spike ? 0.6 : 0, shiny: false, key: "bot-\(hazard)")
    }

    private static var cache: [String: SKTexture] = [:]

    private static func recolored(_ side: Side, tint: UIColor, depth: CGFloat, shiny: Bool, key: String) -> SKTexture {
        if let t = cache[key] { return t }
        let base = UIImage(cgImage: fist(side).cgImage())
        let img = UIGraphicsImageRenderer(size: base.size).image { ctx in
            let r = CGRect(origin: .zero, size: base.size)
            base.draw(in: r)
            // Swap the hue but keep the shading, then cut back to the fist's outline.
            tint.setFill()
            ctx.fill(r, blendMode: .color)
            tint.withAlphaComponent(depth).setFill()
            ctx.fill(r, blendMode: .multiply)
            if shiny { addGloss(ctx.cgContext, in: r) }
            base.draw(in: r, blendMode: .destinationIn, alpha: 1)
        }
        let t = SKTexture(image: img)
        cache[key] = t
        return t
    }

    /// Slanted light stripes, for metal.
    private static func addGloss(_ c: CGContext, in r: CGRect) {
        c.saveGState()
        c.setBlendMode(.screen)
        c.setFillColor(UIColor(white: 1, alpha: 0.45).cgColor)
        for (x, w) in [(0.30, 0.10), (0.46, 0.04)] as [(CGFloat, CGFloat)] {
            c.move(to: CGPoint(x: r.width * (x + 0.2), y: 0))
            c.addLine(to: CGPoint(x: r.width * (x + 0.2 + w), y: 0))
            c.addLine(to: CGPoint(x: r.width * (x + w), y: r.height))
            c.addLine(to: CGPoint(x: r.width * x, y: r.height))
            c.closePath()
            c.fillPath()
        }
        c.restoreGState()
    }

    static func background(size: CGSize) -> SKTexture {
        if let img = UIImage(named: "background") { return SKTexture(image: img) }
        let s = CGSize(width: max(size.width, 1), height: max(size.height, 1))
        let renderer = UIGraphicsImageRenderer(size: s)
        let img = renderer.image { ctx in
            let colors = [
                UIColor(red: 0.18, green: 0.10, blue: 0.38, alpha: 1).cgColor,
                UIColor(red: 0.05, green: 0.06, blue: 0.16, alpha: 1).cgColor,
            ]
            let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 1])!
            ctx.cgContext.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: s.height), options: [])
            // Soft spotlight behind the fists.
            let spot = CGGradient(
                colorsSpace: CGColorSpaceCreateDeviceRGB(),
                colors: [UIColor(white: 1, alpha: 0.12).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray,
                locations: [0, 1])!
            let c = CGPoint(x: s.width / 2, y: s.height * 0.54)
            ctx.cgContext.drawRadialGradient(spot, startCenter: c, startRadius: 0, endCenter: c, endRadius: s.width * 0.8, options: [])
        }
        return SKTexture(image: img)
    }

    /// Renders an emoji into a texture (placeholder art).
    static func emoji(_ e: String, points: CGFloat) -> SKTexture {
        let size = CGSize(width: points, height: points)
        let img = UIGraphicsImageRenderer(size: size).image { _ in
            let str = NSAttributedString(string: e, attributes: [.font: UIFont.systemFont(ofSize: points * 0.8)])
            let b = str.size()
            str.draw(at: CGPoint(x: (size.width - b.width) / 2, y: (size.height - b.height) / 2))
        }
        return SKTexture(image: img)
    }
}
