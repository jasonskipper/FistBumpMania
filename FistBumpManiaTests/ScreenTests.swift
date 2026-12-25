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
        tap("sound", in: s); tap("haptics", in: s); tap("calm", in: s)
        XCTAssertFalse(Store.soundOn)
        XCTAssertFalse(Store.hapticsOn)
        XCTAssertTrue(Store.reduceEffects)
        tap("sound", in: s)
        XCTAssertTrue(Store.soundOn)
        tap("back", in: s)
        XCTAssertTrue(shown is MenuScene)
    }

    func testButtonsDoNotOverlap() {
        for size in Self.sizes {
            for scene in [MenuScene(size: size), SettingsScene(size: size)] as [ScreenScene] {
                scene.rebuild()
                let buttons = scene.children.filter { $0.name != nil }
                for (i, a) in buttons.enumerated() {
                    let fa = a.calculateAccumulatedFrame()
                    XCTAssertTrue(CGRect(origin: .zero, size: size).contains(fa), "\(a.name!) off screen at \(size)")
                    for b in buttons[(i + 1)...] {
                        XCTAssertFalse(fa.intersects(b.calculateAccumulatedFrame()), "\(a.name!) overlaps \(b.name!) at \(size)")
                    }
                }
            }
        }
    }
}
