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

    /// The autopilot learns every lesson, then the chosen mode starts by itself.
    func testTutorialLeadsIntoEveryMode() {
        for mode in GameMode.allCases {
            Store.tutorialDone = false
            let scene = GameScene(size: size, mode: mode, teaching: true)
            play(scene, seconds: 60)
            XCTAssertTrue(Store.tutorialDone, mode.title)
            XCTAssertNil(scene.lesson, mode.title)
            XCTAssertGreaterThan(scene.roundsPlayed, 8, mode.title)
        }
    }

    func testTutorialCostsNothingAndNobodyGetsStuck() {
        // Never touch the screen: lessons with punches move on after a few tries.
        let scene = GameScene(size: size, mode: .duel, teaching: true)
        scene.didMove(to: SKView(frame: CGRect(origin: .zero, size: size)))
        scene.startLesson(.punch)
        for frame in 1...(60 * 60) where scene.lesson == .punch { scene.update(100 + Double(frame) / 60) }
        XCTAssertEqual(scene.lesson, .dodge)
        XCTAssertEqual(scene.state.health, GameState.startHealth)
        XCTAssertEqual(scene.state.score, 0)
        XCTAssertEqual(scene.duelBot, 0)
        scene.skipTutorial()
        XCTAssertTrue(Store.tutorialDone)
        XCTAssertNil(scene.lesson)
    }

    func testReleaseLessonFreezesUntilYouLetGo() {
        let scene = GameScene(size: size, mode: .endless, teaching: true)
        scene.didMove(to: SKView(frame: CGRect(origin: .zero, size: size)))
        scene.startLesson(.release)
        var t = 100.0
        func wait(_ seconds: Int) { for _ in 0..<(seconds * 60) { t += 1.0 / 60; scene.update(t) } }
        wait(10)
        XCTAssertEqual(scene.phase, .hold)
        scene.targetY = scene.sim.botY
        wait(1)
        scene.releaseFromHold()
        wait(1)
        XCTAssertEqual(scene.lessonWins, 1, "letting go then is a clean hit")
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
