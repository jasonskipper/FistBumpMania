import SpriteKit
import XCTest
@testable import FistBumpMania

/// Uses a throwaway save file.
class StoreTestCase: XCTestCase {
    private let suite = "tests"

    override func setUp() {
        super.setUp()
        Store.d = UserDefaults(suiteName: suite)!
        Store.d.removePersistentDomain(forName: suite)
    }

    override func tearDown() {
        Store.d.removePersistentDomain(forName: suite)
        Store.d = .standard
        super.tearDown()
    }
}

/// Taps real positions on each screen, so overlapping or misnamed buttons fail.
final class ScreenTests: StoreTestCase {
    static let sizes = [CGSize(width: 375, height: 667), CGSize(width: 402, height: 874), CGSize(width: 440, height: 956)]

    private func tap(_ name: String, in scene: ScreenScene, file: StaticString = #filePath, line: UInt = #line) {
        guard let node = scene.childNode(withName: name) else {
            return XCTFail("No \(name) on screen", file: file, line: line)
        }
        scene.tap(at: node.position)
    }

    func testMenuOpensEveryModeAndSettings() {
        for size in Self.sizes {
            let menu = MenuScene(size: size)
            var shown: SKScene?
            menu.navigate = { shown = $0 }
            menu.rebuild()
            for mode in GameMode.allCases {
                tap("mode_\(mode.rawValue)", in: menu)
                XCTAssertEqual((shown as? GameScene)?.mode, mode)
            }
            tap("settings", in: menu)
            XCTAssertTrue(shown is SettingsScene)
            tap("skins", in: menu)
            XCTAssertTrue(shown is SkinsScene)
        }
    }

    func testOnlyTheFirstGameStartsWithTheTutorial() {
        let menu = MenuScene(size: Self.sizes[0])
        var shown: SKScene?
        menu.navigate = { shown = $0 }
        menu.rebuild()
        tap("mode_duel", in: menu)
        XCTAssertEqual((shown as? GameScene)?.teaching, true)
        Store.tutorialDone = true
        tap("mode_duel", in: menu)
        XCTAssertEqual((shown as? GameScene)?.teaching, false)
    }

    func testBossSelectOpensOnlyReachedBosses() {
        for size in Self.sizes {
            Store.bossReached = 2
            let menu = MenuScene(size: size)
            var shown: SKScene?
            menu.navigate = { shown = $0 }
            menu.rebuild()
            tap("mode_boss", in: menu)
            let select = shown as! BossSelectScene
            shown = nil
            select.navigate = { shown = $0 }
            select.rebuild()
            tap("boss_3", in: select)
            XCTAssertNil(shown, "locked")
            tap("boss_2", in: select)
            XCTAssertEqual((shown as? GameScene)?.startBoss, 2)
        }
    }

    func testSettingsToggleAndStick() {
        let s = SettingsScene(size: Self.sizes[0])
        var shown: SKScene?
        s.navigate = { shown = $0 }
        s.rebuild()
        XCTAssertTrue(Store.soundOn)
        XCTAssertTrue(Store.hapticsOn)
        XCTAssertFalse(Store.reduceEffects)
        tap("sound", in: s); tap("music", in: s); tap("haptics", in: s); tap("calm", in: s)
        XCTAssertFalse(Store.soundOn)
        XCTAssertFalse(Store.musicOn)
        XCTAssertFalse(Store.hapticsOn)
        XCTAssertTrue(Store.reduceEffects)
        tap("sound", in: s)
        XCTAssertTrue(Store.soundOn)
        tap("howto", in: s)
        XCTAssertEqual((shown as? GameScene)?.teaching, true)
        tap("back", in: s)
        XCTAssertTrue(shown is MenuScene)
    }

    func testBuyingASkinFromTheShop() {
        let s = SkinsScene(size: Self.sizes[0])
        s.rebuild()
        tap("skin_ice", in: s)
        XCTAssertEqual(Store.wallet, Wallet(), "too poor: nothing changes")
        Store.wallet.earn(40)
        tap("skin_ice", in: s)
        XCTAssertEqual(Store.wallet.coins, 10)
        XCTAssertEqual(Store.wallet.selected, .ice)
        tap("skin_classic", in: s)
        XCTAssertEqual(Store.wallet.selected, .classic)
        tap("skin_ice", in: s)
        XCTAssertEqual(Store.wallet.selected, .ice)
        XCTAssertEqual(Store.wallet.coins, 10, "wearing an owned skin is free")
    }

    /// The outlined picture must sit exactly on the text, however the label is aligned.
    func testOutlinedTextStaysOnItsLabel() throws {
        for h in [SKLabelHorizontalAlignmentMode.left, .center, .right] {
            for v in [SKLabelVerticalAlignmentMode.top, .center, .bottom] {
                let l = SKLabelNode()
                l.horizontalAlignmentMode = h
                l.verticalAlignmentMode = v
                l.position = CGPoint(x: 50, y: 80)
                l.setScale(0.5)
                l.setCentered("1250", size: 36, color: .white)
                XCTAssertEqual(l.xScale, 0.5)
                l.setScale(1)
                let picture = try XCTUnwrap(l.children.first as? OutlinedText)
                XCTAssertEqual(picture.position.x + 50, l.frame.midX, accuracy: 0.5)
                XCTAssertEqual(picture.position.y + 80, l.frame.midY, accuracy: 0.5)
                XCTAssertEqual(picture.size.width, l.frame.width, accuracy: 20)
            }
        }
    }

    func testButtonsDoNotOverlap() {
        for size in Self.sizes {
            for scene in [MenuScene(size: size), SettingsScene(size: size), SkinsScene(size: size), BossSelectScene(size: size)] as [ScreenScene] {
                scene.rebuild()
                let buttons = scene.children.filter { $0.name != nil }
                for (i, a) in buttons.enumerated() {
                    let fa = a.calculateAccumulatedFrame()
                    XCTAssertTrue(CGRect(origin: .zero, size: size).contains(fa), "\(a.name!) off screen at \(size)")
                    for b in buttons[(i + 1)...] {
                        let fb = b.calculateAccumulatedFrame()
                        XCTAssertFalse(fa.intersects(fb), "\(a.name!) \(fa) overlaps \(b.name!) \(fb) at \(size)")
                    }
                }
            }
        }
    }
}
