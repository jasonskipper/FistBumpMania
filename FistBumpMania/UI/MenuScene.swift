import SpriteKit
import UIKit

/// Mode-select screen.
final class MenuScene: ScreenScene {

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        #if DEBUG
        // Test hooks: `-mode boss` jumps straight into a mode, `-screen settings` into a screen.
        let args = ProcessInfo.processInfo.arguments
        func value(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        guard !MenuScene.usedLaunchArguments else { return }
        MenuScene.usedLaunchArguments = true
        if let m = value("-mode").flatMap(GameMode.init(rawValue:)) {
            run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.start(m) }]))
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
        for (text, dy) in [("FIST BUMP", CGFloat(52)), ("MANIA", 100)] {
            label(text, size: 46, color: Grade.perfect.color, at: CGPoint(x: size.width / 2, y: top - dy))
        }
        for (e, x) in [("🤜", 0.14), ("🤛", 0.86)] {
            label(e, size: 48, at: CGPoint(x: size.width * x, y: top - 95))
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
            label(mode.emoji, size: 34, at: CGPoint(x: -cardW / 2 + 36, y: 0), name: name, in: card)
            label(mode.title, size: 22, at: CGPoint(x: left, y: 20), align: .left, name: name, in: card)
            label(mode.subtitle, size: 13, color: UIColor(white: 1, alpha: 0.65), at: CGPoint(x: left, y: -3),
                  align: .left, name: name, in: card)
            let best = Store.best(mode)
            label(best > 0 ? "BEST \(best)" : "NEW", size: 13, color: Grade.perfect.color, at: CGPoint(x: left, y: -23),
                  align: .left, name: name, in: card)
            y -= cardH + gap
        }

        button("⚙️ SETTINGS", name: "settings", width: 170, at: CGPoint(x: size.width / 2, y: 78))
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        label("v\(version)", size: 12, color: UIColor(white: 1, alpha: 0.45), at: CGPoint(x: size.width / 2, y: 32))
    }

    override func tapped(_ name: String) {
        if name == "settings" {
            Audio.play(.tap)
            navigate(SettingsScene(size: size))
        } else if name.hasPrefix("mode_"), let m = GameMode(rawValue: String(name.dropFirst(5))) {
            start(m)
        }
    }

    private func start(_ mode: GameMode) {
        Haptics.medium()
        Audio.play(.tap)
        navigate(GameScene(size: size, mode: mode))
    }
}
