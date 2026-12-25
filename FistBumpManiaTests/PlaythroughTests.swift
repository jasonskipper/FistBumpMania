import SpriteKit
import XCTest
@testable import FistBumpMania

/// Runs the real game loop with the autopilot, faster than real time,
/// and checks that no mode, boss or hazard gets stuck.
final class PlaythroughTests: StoreTestCase {
    override func setUp() {
        super.setUp()
        Store.soundOn = false
        Store.hapticsOn = false
    }

    private func play(_ scene: GameScene, seconds: Int) {
        let view = SKView(frame: CGRect(origin: .zero, size: scene.size))
        scene.autopilotOn = true
        scene.didMove(to: view)
        for frame in 1...(seconds * 60) { scene.update(100 + Double(frame) / 60) }
    }

    private let size = CGSize(width: 402, height: 874)

    func testEveryModeKeepsGoing() {
        for mode in GameMode.allCases {
            let scene = GameScene(size: size, mode: mode)
            play(scene, seconds: 60)
            XCTAssertGreaterThan(scene.roundsPlayed, 12, mode.title)
        }
    }

    func testEveryBossKeepsGoing() {
        for (i, boss) in Campaign.bosses.enumerated() {
            let scene = GameScene(size: size, mode: .boss, startBoss: i)
            play(scene, seconds: 60)
            XCTAssertGreaterThan(scene.roundsPlayed, 10, boss.name)
        }
    }

    func testEveryHazardKeepsGoing() {
        for h in Hazard.allCases {
            let scene = GameScene(size: size, mode: .endless)
            scene.forcedHazard = h
            play(scene, seconds: 45)
            XCTAssertGreaterThan(scene.roundsPlayed, 8, h.rawValue)
            XCTAssertTrue(Store.seenTips.contains(h.rawValue))
        }
    }
}
