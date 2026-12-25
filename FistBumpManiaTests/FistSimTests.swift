import XCTest
@testable import FistBumpMania

final class FistSimTests: XCTestCase {
    private let dt: CGFloat = 1 / 60

    private func makeSim(playerY: CGFloat = 300, botY: CGFloat = 300) -> FistSim {
        var s = FistSim()
        s.playerRestX = 50
        s.botRestX = 260
        s.startRound()
        s.playerY = playerY
        s.botY = botY
        s.botX = s.botRestX + s.pullback   // fully wound up
        return s
    }

    /// Runs until something happens, launching each fist after its delay (nil = never).
    private func play(_ s: inout FistSim, player: CGFloat?, bot: CGFloat?) -> FistSim.Event? {
        var t: CGFloat = 0
        while t < 5 {
            if let player, t >= player { s.playerLaunched = true }
            if let bot, t >= bot { s.botLaunched = true }
            s.move(dt)
            if let e = s.collide() { return e }
            t += dt
        }
        return nil
    }

    func testPunchingTogetherIsPerfect() {
        var s = makeSim()
        XCTAssertEqual(play(&s, player: 0, bot: 0), .bump)
        XCTAssertEqual(s.timingError, 0, accuracy: 0.001)
        XCTAssertEqual(s.grades().overall, .perfect)
    }

    func testTimingErrorMeasuresTheGapBetweenPunches() {
        var late = makeSim()
        XCTAssertEqual(play(&late, player: 0.1, bot: 0), .bump)
        XCTAssertEqual(late.timingError, -0.1, accuracy: 0.02)
        var early = makeSim()
        XCTAssertEqual(play(&early, player: 0, bot: 0.1), .bump)
        XCTAssertEqual(early.timingError, 0.1, accuracy: 0.02)
    }

    func testOverallIsTheWorseGrade() {
        var s = makeSim(playerY: 300 + 90 * 0.4)
        XCTAssertEqual(play(&s, player: 0, bot: 0), .bump)
        let g = s.grades()
        XCTAssertEqual(g.timing, .perfect)
        XCTAssertEqual(g.alignment, .good)
        XCTAssertEqual(g.overall, .good)
    }

    func testTooEarlyOuchAndMissed() {
        var early = makeSim()
        XCTAssertEqual(play(&early, player: 0, bot: nil), .tooEarly)
        var ouch = makeSim()
        XCTAssertEqual(play(&ouch, player: nil, bot: 0), .ouch)
        var missed = makeSim(playerY: 500)
        XCTAssertEqual(play(&missed, player: 0, bot: 0), .missed)
    }

    func testDodging() {
        var away = makeSim(playerY: 500)
        away.dodgeable = true
        XCTAssertEqual(play(&away, player: nil, bot: 0), .dodged)
        var inTheWay = makeSim()
        inTheWay.dodgeable = true
        XCTAssertEqual(play(&inTheWay, player: nil, bot: 0), .ouch)
        var notDodgeable = makeSim(playerY: 500)
        XCTAssertEqual(play(&notDodgeable, player: nil, bot: 0), .ouch)
    }

    func testCannotLaunchOnceTheFistIsFlyingPast() {
        var s = makeSim(playerY: 500)
        s.dodgeable = true
        s.botLaunched = true
        while !s.dodging { s.move(dt); XCTAssertNil(s.collide()) }
        XCTAssertFalse(s.canLaunch)
    }
}
