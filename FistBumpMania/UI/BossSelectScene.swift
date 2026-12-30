import SpriteKit

/// Start a boss run from any boss you have reached.
final class BossSelectScene: ScreenScene {
    override func build() {
        let compact = size.height < 700
        let top = size.height - topInset(view: view, size: size)
        label("BOSS BUMPS", size: 38, color: Grade.perfect.color, at: CGPoint(x: size.width / 2, y: top - 42))
        let w = min(size.width - 48, 360)
        let gap: CGFloat = compact ? 6 : 10
        let listTop = top - (compact ? 72 : 90)
        let count = CGFloat(Campaign.bosses.count)
        let h = min(62, (listTop - 114 - gap * (count - 1)) / count)
        var y = listTop - h / 2
        for (i, boss) in Campaign.bosses.enumerated() {
            let name = "boss_\(i)"
            let open = i <= Store.bossReached
            let row = panel(size: CGSize(width: w, height: h), at: CGPoint(x: size.width / 2, y: y), name: name,
                            highlighted: i == Store.bossReached)
            let color = UIColor(white: 1, alpha: open ? 1 : 0.4)
            let face = SKSpriteNode(texture: Art.foe(boss.profile.art))
            face.size = CGSize(width: h * 1.05, height: h * 1.05 * 222 / 240)
            face.position = CGPoint(x: -w / 2 + 78, y: 2)
            face.zPosition = 1
            if !open {   // just a silhouette
                face.color = Art.ink
                face.colorBlendFactor = 1
            }
            row.addChild(face)
            label("\(i + 1)", size: 20, color: open ? Grade.perfect.color : color, at: CGPoint(x: -w / 2 + 28, y: 0), name: name, in: row)
            label(open ? boss.name : "???", size: 19, color: color, at: CGPoint(x: -w / 2 + 116, y: 0), align: .left, name: name, in: row)
            if open {
                label("FIGHT", size: 17, color: Grade.perfect.color, at: CGPoint(x: w / 2 - 20, y: 0), align: .right, name: name, in: row)
            } else {
                let lock = Art.icon("lock", size: 24)
                lock.position = CGPoint(x: w / 2 - 32, y: 0)
                lock.zPosition = 1
                row.addChild(lock)
            }
            y -= h + gap
        }
        button("BACK", name: "back", width: 160, at: CGPoint(x: size.width / 2, y: 78))
    }

    override func tapped(_ name: String) {
        if name == "back" {
            Audio.play(.tap)
            navigate(MenuScene(size: size))
        } else if name.hasPrefix("boss_"), let i = Int(name.dropFirst(5)) {
            guard i <= Store.bossReached else { return Audio.play(.bumpWeak) }
            Haptics.medium()
            Audio.play(.tap)
            navigate(GameScene(size: size, mode: .boss, startBoss: i))
        }
    }
}
