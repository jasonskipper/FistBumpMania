import XCTest
@testable import FistBumpMania

final class HazardTests: XCTestCase {
    func testPickFollowsTheChances() {
        let table: [(Hazard, Double)] = [(.spike, 0.2), (.ice, 0.3)]
        XCTAssertEqual(Hazard.pick(roll: 0, from: table), .spike)
        XCTAssertEqual(Hazard.pick(roll: 0.19, from: table), .spike)
        XCTAssertEqual(Hazard.pick(roll: 0.2, from: table), .ice)
        XCTAssertNil(Hazard.pick(roll: 0.5, from: table))
        XCTAssertNil(Hazard.pick(roll: 0, from: []))
    }

    func testHazardsArriveOneAtATime() {
        func count(_ level: Int) -> Int { Hazard.table(mode: .endless, level: level, boss: nil).count }
        XCTAssertEqual((1...7).map(count), [0, 0, 1, 2, 3, 4, 4])
    }

    func testChancesNeverExceedOne() {
        for boss in Campaign.bosses {
            XCTAssertLessThanOrEqual(boss.hazards.reduce(0) { $0 + $1.1 }, 1, boss.name)
        }
    }
}

final class BossTests: XCTestCase {
    func testMoveChanceAndAnger() {
        let tina = Campaign.bosses[1]
        XCTAssertEqual(tina.move(roll: 0.1, angry: false), .doubleFeint)
        XCTAssertNil(tina.move(roll: 0.6, angry: false))
        XCTAssertEqual(tina.move(roll: 0.6, angry: true), .doubleFeint)
        XCTAssertNil(Campaign.bosses[0].move(roll: 0, angry: true))
    }

    func testAngryFromHalfHealth() {
        let roy = Campaign.bosses[0]   // 5 hp
        XCTAssertFalse(roy.isAngry(hp: 3))
        XCTAssertTrue(roy.isAngry(hp: 2))
        XCTAssertFalse(roy.isAngry(hp: 0))
    }

    func testTheChampUsesEveryMove() {
        let champ = Campaign.bosses.last!
        let seen = Set((0..<1000).compactMap { champ.move(roll: Double($0) / 1000, angry: false) })
        XCTAssertEqual(seen, Set(BossMove.allCases))
    }
}

final class FeverTests: XCTestCase {
    private func hit(_ s: inout GameState, times: Int) {
        for _ in 0..<times { s.applyBump(.great); _ = s.endRound() }
    }

    func testStartsAfterTenCleanHitsAndLastsFiveRounds() {
        var s = GameState()
        hit(&s, times: 9)
        XCTAssertFalse(s.inFever)
        s.applyBump(.great)
        XCTAssertTrue(s.endRound())
        XCTAssertEqual(s.feverLeft, 5)
        hit(&s, times: 4)
        XCTAssertTrue(s.inFever)
        hit(&s, times: 1)
        XCTAssertFalse(s.inFever)
        XCTAssertEqual(s.feverMeter, 0)
    }

    func testDoublesPoints() {
        var s = GameState()
        s.startFever()
        XCTAssertEqual(s.applyBump(.great).points, 100)
        XCTAssertEqual(s.applyDodge(), 150)
    }

    func testWeakBumpResetsTheMeterAndDamageEndsFever() {
        var s = GameState()
        hit(&s, times: 6)
        s.applyBump(.weak)
        XCTAssertEqual(s.feverMeter, 0)
        s.startFever()
        s.applyDamage()
        XCTAssertFalse(s.inFever)
    }
}
