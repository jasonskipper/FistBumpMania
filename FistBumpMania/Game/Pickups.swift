import SpriteKit
import UIKit

enum Powerup: CaseIterable, Hashable {
    case giant, focus, magnet, shield, double

    var emoji: String {
        switch self {
        case .giant: return "🍄"
        case .focus: return "🎯"
        case .magnet: return "🧲"
        case .shield: return "🛡️"
        case .double: return "💎"
        }
    }
    var title: String {
        switch self {
        case .giant: return "GIANT FIST!"
        case .focus: return "FOCUS!"
        case .magnet: return "MAGNET!"
        case .shield: return "SHIELD!"
        case .double: return "DOUBLE POINTS!"
        }
    }
    /// How many rounds it lasts (shield lasts until it absorbs a hit).
    var rounds: Int {
        switch self {
        case .giant, .focus, .magnet: return 3
        case .double: return 4
        case .shield: return 99
        }
    }
}

enum OrbKind: Equatable {
    case heart, star, power(Powerup), bomb

    var emoji: String {
        switch self {
        case .heart: return "❤️"
        case .star: return "⭐️"
        case .bomb: return "💣"
        case .power(let p): return p.emoji
        }
    }

    /// Weighted random pick. Hearts only appear when you are hurt.
    static func random(health: Int, rng: GameRNG) -> OrbKind {
        var table: [(OrbKind, Double)] = [(.star, 0.30), (.bomb, 0.25)]
        table.append((.power(Powerup.allCases[rng.int(0..<Powerup.allCases.count)]), 0.25))
        if health < GameState.maxHealth { table.append((.heart, 0.30)) }
        let total = table.reduce(0) { $0 + $1.1 }
        var roll = rng.double(in: 0...total)
        for (kind, w) in table {
            roll -= w
            if roll <= 0 { return kind }
        }
        return .star
    }
}

/// Timed powerups, counted in rounds.
struct ActivePowerups {
    private var rounds: [Powerup: Int] = [:]

    func isActive(_ p: Powerup) -> Bool { (rounds[p] ?? 0) > 0 }
    mutating func activate(_ p: Powerup) { rounds[p] = p.rounds }

    /// Returns true (and removes the shield) if a shield was active.
    mutating func consumeShield() -> Bool {
        guard isActive(.shield) else { return false }
        rounds[.shield] = nil
        return true
    }

    mutating func endRound() {
        for (p, n) in rounds where p != .shield {
            rounds[p] = n - 1
            if n - 1 <= 0 { rounds[p] = nil }
        }
    }

    /// For the HUD: (powerup, rounds left or nil for shield).
    var list: [(Powerup, Int?)] {
        Powerup.allCases.compactMap { p in
            guard let n = rounds[p] else { return nil }
            return (p, p == .shield ? nil : n)
        }
    }
}

/// A floating pickup/hazard sitting mid-screen. Your flying fist collects it.
final class OrbNode: SKNode {
    let kind: OrbKind
    let radius: CGFloat
    private(set) var isActive = true

    init(kind: OrbKind, radius: CGFloat) {
        self.kind = kind
        self.radius = radius
        super.init()
        let glow = SKShapeNode(circleOfRadius: radius)
        glow.fillColor = (kind == .bomb ? UIColor.red : UIColor.white).withAlphaComponent(0.18)
        glow.strokeColor = (kind == .bomb ? UIColor.red : UIColor.white).withAlphaComponent(0.5)
        glow.lineWidth = 2
        addChild(glow)
        let label = SKLabelNode(text: kind.emoji)
        label.fontSize = radius * 1.4
        label.verticalAlignmentMode = .center
        addChild(label)
        zPosition = 4
        run(.repeatForever(.sequence([.scale(to: 1.12, duration: 0.5), .scale(to: 0.95, duration: 0.5)])))
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) not used") }

    func collect() {
        isActive = false
        removeAllActions()
        run(.sequence([.group([.scale(to: 1.8, duration: 0.2), .fadeOut(withDuration: 0.2)]), .removeFromParent()]))
    }

    func expire() {
        isActive = false
        removeAllActions()
        run(.sequence([.fadeOut(withDuration: 0.25), .removeFromParent()]))
    }
}
