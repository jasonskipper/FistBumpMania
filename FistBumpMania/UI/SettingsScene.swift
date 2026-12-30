import SpriteKit

final class SettingsScene: ScreenScene {
    private struct Row { let name, title, note: String; let on: Bool }

    private var rows: [Row] {
        [Row(name: "sound", title: "SOUND", note: "Follows your silent switch", on: Store.soundOn),
         Row(name: "music", title: "MUSIC", note: "Steps aside for your own music", on: Store.musicOn),
         Row(name: "haptics", title: "HAPTICS", note: "Vibration on hits", on: Store.hapticsOn),
         Row(name: "calm", title: "REDUCED EFFECTS", note: "No shaking, flashing or slow-mo", on: Store.reduceEffects)]
    }

    override func build() {
        let top = size.height - topInset(view: view, size: size)
        label("SETTINGS", size: 40, color: Grade.perfect.color, at: CGPoint(x: size.width / 2, y: top - 60))
        let w = min(size.width - 48, 360)
        var y = top - 150
        for r in rows {
            let node = panel(size: CGSize(width: w, height: 78), at: CGPoint(x: size.width / 2, y: y), name: r.name)
            label(r.title, size: 20, at: CGPoint(x: -w / 2 + 22, y: 13), align: .left, name: r.name, in: node)
            label(r.note, size: 13, color: UIColor(white: 1, alpha: 0.65), at: CGPoint(x: -w / 2 + 22, y: -14),
                  align: .left, name: r.name, in: node)
            label(r.on ? "ON" : "OFF", size: 20, color: r.on ? Grade.perfect.color : UIColor(white: 1, alpha: 0.45),
                  at: CGPoint(x: w / 2 - 22, y: 13), align: .right, name: r.name, in: node)
            y -= 92
        }
        let half = (w - 12) / 2
        button("HOW TO PLAY", name: "howto", width: half, at: CGPoint(x: size.width / 2 - half / 2 - 6, y: 78))
        button("BACK", name: "back", width: half, at: CGPoint(x: size.width / 2 + half / 2 + 6, y: 78))
    }

    override func tapped(_ name: String) {
        switch name {
        case "sound": Store.soundOn.toggle()
        case "music":
            Store.musicOn.toggle()
            Audio.refreshMusic()
        case "haptics": Store.hapticsOn.toggle()
        case "calm": Store.reduceEffects.toggle()
        case "howto":
            Audio.play(.tap)
            navigate(GameScene(size: size, mode: .endless, teaching: true))
            return
        case "back":
            Audio.play(.tap)
            navigate(MenuScene(size: size))
            return
        default: return
        }
        Haptics.light()
        Audio.play(.tap)
        rebuild()
    }
}
