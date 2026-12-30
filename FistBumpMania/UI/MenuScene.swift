import SpriteKit
import UIKit

/// Mode-select screen.
final class MenuScene: ScreenScene {

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        #if DEBUG
        // Test hooks: `-mode boss` jumps straight into a mode, `-screen settings` into a screen,
        // `-boss 3` into a boss fight, `-skin golden` puts on a skin (and resets coins).
        let value = GameScene.launchValue
        // `-tutorial` with a mode starts with the tutorial.
        let teach = ProcessInfo.processInfo.arguments.contains("-tutorial")
        guard !MenuScene.usedLaunchArguments else { return }
        MenuScene.usedLaunchArguments = true
        if let skin = value("-skin").flatMap(Skin.init(rawValue:)) {
            var w = Wallet()
            w.earn(skin.price)
            _ = w.buy(skin)
            Store.wallet = w
        }
        if let n = value("-boss").flatMap(Int.init), Campaign.bosses.indices.contains(n - 1) {
            Store.bossReached = max(Store.bossReached, n - 1)
            run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in
                guard let self else { return }
                self.navigate(GameScene(size: self.size, mode: .boss, startBoss: n - 1))
            }]))
        } else if let m = value("-mode").flatMap(GameMode.init(rawValue:)) {
            run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.start(m, teaching: teach) }]))
        } else if let s = value("-screen") {
            run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.tapped(s) }]))
        }
        #endif
    }

    #if DEBUG
    private static var usedLaunchArguments = false
    #endif

    override func build() {
        let top = size.height - topInset(view: view, size: size)
        if !Effects.calm { addDriftingFists() }
        for (text, dy) in [("FIST BUMP", CGFloat(52)), ("MANIA", 100)] {
            let l = label(text, size: 54, color: Grade.perfect.color, at: CGPoint(x: size.width / 2, y: top - dy))
            if !Effects.calm {
                // Kick in time with the fists.
                l.run(.repeatForever(.sequence([.wait(forDuration: 1.35), .scale(to: 1.06, duration: 0.07),
                                                .scale(to: 1, duration: 0.18)])))
            }
        }
        let foe = Art.foes.randomElement() ?? "roy"
        for (texture, x, push) in [(Art.playerFist(Store.wallet.selected, .punch), 0.13, CGFloat(16)), (Art.foe(foe), 0.87, -16)] {
            let l = SKSpriteNode(texture: texture)
            Art.anchorFist(l, facingLeft: push < 0)
            l.size = Art.fistSize(62)
            l.position = CGPoint(x: size.width * x, y: top - 95)
            addChild(l)
            if !Effects.calm {
                l.run(.repeatForever(.sequence([.moveBy(x: -push / 2, y: 0, duration: 1.25),
                                                .moveBy(x: push * 1.5, y: 0, duration: 0.1),
                                                .moveBy(x: -push, y: 0, duration: 0.25)])))
            }
        }

        // Mode cards fill the space between the title and the bottom buttons.
        let cardW = min(size.width - 48, 360)
        let gap: CGFloat = size.height < 700 ? 10 : 14
        let cardsTop = top - (size.height < 700 ? 136 : 172)
        let count = CGFloat(GameMode.allCases.count)
        let cardH = min(88, (cardsTop - 114 - gap * (count - 1)) / count)
        var y = cardsTop - cardH / 2
        for mode in GameMode.allCases {
            let name = "mode_\(mode.rawValue)"
            let card = panel(size: CGSize(width: cardW, height: cardH), at: CGPoint(x: size.width / 2, y: y), name: name)
            let left = -cardW / 2 + 70
            let icon = Art.icon(mode.icon, size: 46)
            icon.position = CGPoint(x: -cardW / 2 + 38, y: 0)
            icon.zPosition = 1
            card.addChild(icon)
            label(mode.title, size: 22, at: CGPoint(x: left, y: 20), align: .left, name: name, in: card)
            label(mode.subtitle, size: 13, color: UIColor(white: 1, alpha: 0.65), at: CGPoint(x: left, y: -3),
                  align: .left, name: name, in: card)
            let best = Store.best(mode)
            label(best > 0 ? "BEST \(best)" : "NEW", size: 13, color: Grade.perfect.color, at: CGPoint(x: left, y: -23),
                  align: .left, name: name, in: card)
            y -= cardH + gap
        }

        let half = (cardW - 12) / 2
        button("SKINS", icon: "palette", name: "skins", width: half, at: CGPoint(x: size.width / 2 - half / 2 - 6, y: 78))
        button("SETTINGS", icon: "gear", name: "settings", width: half, at: CGPoint(x: size.width / 2 + half / 2 + 6, y: 78))
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        label("\(Store.wallet.coins) coins  •  v\(version)", size: 12, color: UIColor(white: 1, alpha: 0.45), at: CGPoint(x: size.width / 2, y: 32))
    }

    /// Faint fists floating up behind the menu.
    private func addDriftingFists() {
        for i in 0..<8 {
            let left = i % 2 == 1
            let l = SKSpriteNode(texture: left ? Art.foe(Art.foes[i]) : Art.playerFist(.classic))
            l.size = Art.fistSize(.random(in: 30...60))
            l.position = CGPoint(x: .random(in: 0...size.width), y: .random(in: 0...size.height))
            addChild(l)
            l.alpha = 0.14
            l.zPosition = -5
            let speed = CGFloat.random(in: 14...30)
            let height = size.height
            l.run(.repeatForever(.sequence([
                .moveBy(x: 0, y: speed, duration: 1),
                .run { [weak l] in if let l, l.position.y > height + 40 { l.position.y = -40 } },
            ])))
        }
    }

    override func tapped(_ name: String) {
        if name == "settings" {
            Audio.play(.tap)
            navigate(SettingsScene(size: size))
        } else if name == "skins" {
            Audio.play(.tap)
            navigate(SkinsScene(size: size))
        } else if name == "bosses" || (name == "mode_boss" && Store.bossReached > 0) {
            Audio.play(.tap)
            navigate(BossSelectScene(size: size))
        } else if name.hasPrefix("mode_"), let m = GameMode(rawValue: String(name.dropFirst(5))) {
            start(m, teaching: !Store.tutorialDone)   // first game ever: learn, then play
        }
    }

    private func start(_ mode: GameMode, teaching: Bool) {
        Haptics.medium()
        Audio.play(.tap)
        navigate(GameScene(size: size, mode: mode, teaching: teaching))
    }
}
