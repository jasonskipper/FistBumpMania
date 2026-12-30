import SpriteKit

/// Skin shop: buy with coins earned by playing, or put on one you own.
final class SkinsScene: ScreenScene {
    private var message: String?

    override func build() {
        let wallet = Store.wallet
        let compact = size.height < 700
        let top = size.height - topInset(view: view, size: size)
        label("FIST SKINS", size: 38, color: Grade.perfect.color, at: CGPoint(x: size.width / 2, y: top - 42))
        let coins = IconText("\(wallet.coins)", icon: "coin", size: 24, color: .white)
        coins.position = CGPoint(x: size.width / 2, y: top - 82)
        addChild(coins)
        label(message ?? "Earn a coin for every 100 points", size: 13, color: UIColor(white: 1, alpha: 0.65),
              at: CGPoint(x: size.width / 2, y: top - 108))

        let w = min(size.width - 48, 360)
        let gap: CGFloat = compact ? 8 : 12
        let listTop = top - (compact ? 124 : 140)
        let count = CGFloat(Skin.allCases.count)
        let h = min(84, (listTop - 114 - gap * (count - 1)) / count)
        var y = listTop - h / 2
        for skin in Skin.allCases {
            let name = "skin_\(skin.rawValue)"
            let owned = wallet.owned.contains(skin)
            let on = wallet.selected == skin
            let row = panel(size: CGSize(width: w, height: h), at: CGPoint(x: size.width / 2, y: y), name: name, highlighted: on)
            let fist = SKSpriteNode(texture: Art.playerFist(skin))
            fist.size = CGSize(width: h * 1.02, height: h * 1.02 * 222 / 240)
            fist.position = CGPoint(x: -w / 2 + 54, y: 3)
            fist.zPosition = 1
            row.addChild(fist)
            label(skin.title, size: 20, at: CGPoint(x: -w / 2 + 106, y: 0), align: .left, name: name, in: row)
            let status = on ? "ON" : owned ? "WEAR" : "\(skin.price)"
            if !owned {
                let coin = Art.icon("coin", size: 22)
                coin.position = CGPoint(x: w / 2 - 78, y: 0)
                coin.zPosition = 1
                row.addChild(coin)
            }
            let bright = on || owned || wallet.coins >= skin.price
            label(status, size: 18, color: bright ? Grade.perfect.color : UIColor(white: 1, alpha: 0.45),
                  at: CGPoint(x: w / 2 - 20, y: 0), align: .right, name: name, in: row)
            y -= h + gap
        }
        button("BACK", name: "back", width: 160, at: CGPoint(x: size.width / 2, y: 78))
    }

    override func tapped(_ name: String) {
        if name == "back" {
            Audio.play(.tap)
            navigate(MenuScene(size: size))
            return
        }
        guard name.hasPrefix("skin_"), let skin = Skin(rawValue: String(name.dropFirst(5))) else { return }
        var wallet = Store.wallet
        if wallet.select(skin) {
            message = nil
            Haptics.light()
            Audio.play(.tap)
        } else if wallet.buy(skin) {
            message = "\(skin.title) unlocked!"
            Haptics.success()
            Audio.play(.buy)
        } else {
            message = "You need \(skin.price - wallet.coins) more coins for \(skin.title)"
            Haptics.error()
            Audio.play(.bumpWeak)
        }
        Store.wallet = wallet
        rebuild()
    }
}
