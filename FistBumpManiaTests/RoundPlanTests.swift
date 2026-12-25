import XCTest
@testable import FistBumpMania

final class RoundPlanTests: XCTestCase {
    func testDailyRoundsRepeatExactly() {
        for round in 0..<50 {
            XCTAssertEqual(RoundPlan.daily(day: 20261225, round: round),
                           RoundPlan.daily(day: 20261225, round: round))
        }
    }

    func testDaysAndRoundsDiffer() {
        let a = RoundPlan.daily(day: 20261225, round: 0)
        XCTAssertNotEqual(a, RoundPlan.daily(day: 20261225, round: 1))
        XCTAssertNotEqual(a, RoundPlan.daily(day: 20261226, round: 0))
    }

    func testValuesStayInRange() {
        for round in 0..<300 {
            let p = RoundPlan.daily(day: 20270101, round: round)
            XCTAssertTrue((0...1).contains(p.height))
            XCTAssertTrue((0.8...1.6).contains(p.wait))
            XCTAssertTrue((-1...1).contains(p.windupRoll))
            XCTAssertTrue((0...1).contains(p.orbHeight))
            XCTAssertTrue((0...1).contains(p.moveRoll))
        }
    }

    func testFeintsAreBounded() {
        let p = RoundPlan.daily(day: 20261225, round: 0)
        XCTAssertFalse(p.feints(windup: RoundPlan.maxWindups, chance: 1.1))
        XCTAssertTrue(p.feints(windup: 0, chance: 1.1))
        XCTAssertFalse(p.feints(windup: 0, chance: 0))
    }

    func testNoHeartsWhenNotAllowed() {
        let rng = GameRNG(seed: 5)
        for _ in 0..<300 { XCTAssertNotEqual(OrbKind.random(allowHearts: false, rng: rng), .heart) }
    }

    func testDayKeyIsGregorian() {
        var c = DateComponents()
        c.year = 2026; c.month = 12; c.day = 25; c.hour = 12
        let date = Calendar(identifier: .gregorian).date(from: c)!
        XCTAssertEqual(Store.dailyKey(date: date), 20261225)
    }
}
