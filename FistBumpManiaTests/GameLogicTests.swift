import XCTest
@testable import FistBumpMania

final class GradingTests: XCTestCase {
    func testTimingWindows() {
        XCTAssertEqual(Grading.timingGrade(error: 0.0), .perfect)
        XCTAssertEqual(Grading.timingGrade(error: 0.044), .perfect)
        XCTAssertEqual(Grading.timingGrade(error: -0.07), .great)   // sign ignored
        XCTAssertEqual(Grading.timingGrade(error: 0.15), .good)
        XCTAssertEqual(Grading.timingGrade(error: 0.5), .weak)
    }

    func testFocusWidensTimingWindows() {
        XCTAssertEqual(Grading.timingGrade(error: 0.06), .great)
        XCTAssertEqual(Grading.timingGrade(error: 0.06, scale: 1.6), .perfect)
    }

    func testAlignmentWindows() {
        XCTAssertEqual(Grading.alignmentGrade(offset: 0.05), .perfect)
        XCTAssertEqual(Grading.alignmentGrade(offset: -0.2), .great)
        XCTAssertEqual(Grading.alignmentGrade(offset: 0.5), .good)
        XCTAssertEqual(Grading.alignmentGrade(offset: 0.7), .weak)
    }

    func testWorseGradeWins() {
        XCTAssertEqual(min(Grade.perfect, Grade.good), .good)
    }

    func testMultiplier() {
        XCTAssertEqual(Grading.multiplier(combo: 0), 1)
        XCTAssertEqual(Grading.multiplier(combo: 2), 1)
        XCTAssertEqual(Grading.multiplier(combo: 3), 2)
        XCTAssertEqual(Grading.multiplier(combo: 9), 4)
    }
}

final class GameStateTests: XCTestCase {
    func testPerfectBumpScoresAndBuildsCombo() {
        var s = GameState()
        let r = s.applyBump(.perfect)
        XCTAssertEqual(r.points, 100)
        XCTAssertEqual(s.combo, 1)
        XCTAssertEqual(s.bumps, 1)
    }

    func testWeakResetsCombo() {
        var s = GameState()
        s.applyBump(.perfect); s.applyBump(.perfect)
        s.applyBump(.weak)
        XCTAssertEqual(s.combo, 0)
    }

    func testThreePerfectsHeal() {
        var s = GameState()
        s.health = 3
        s.applyBump(.perfect); s.applyBump(.perfect)
        let r = s.applyBump(.perfect)
        XCTAssertTrue(r.healed)
        XCTAssertEqual(s.health, 4)
    }

    func testHealCapsAtMax() {
        var s = GameState()
        s.health = GameState.maxHealth
        XCTAssertFalse(s.heal())
        XCTAssertEqual(s.health, GameState.maxHealth)
    }

    func testDamageResetsComboAndStreak() {
        var s = GameState()
        s.applyBump(.perfect); s.applyBump(.perfect)
        s.applyDamage()
        XCTAssertEqual(s.combo, 0)
        XCTAssertEqual(s.perfectStreak, 0)
        XCTAssertEqual(s.health, GameState.startHealth - 1)
    }

    func testDoublePointsBonus() {
        var s = GameState()
        XCTAssertEqual(s.applyBump(.great, bonus: 2).points, 100)
    }
}

final class PowerupTests: XCTestCase {
    func testRoundsCountDown() {
        var p = ActivePowerups()
        p.activate(.giant)
        XCTAssertTrue(p.isActive(.giant))
        p.endRound(); p.endRound(); p.endRound()
        XCTAssertFalse(p.isActive(.giant))
    }

    func testShieldLastsUntilConsumed() {
        var p = ActivePowerups()
        p.activate(.shield)
        for _ in 0..<10 { p.endRound() }
        XCTAssertTrue(p.consumeShield())
        XCTAssertFalse(p.consumeShield())
    }
}

final class RNGTests: XCTestCase {
    func testSeededIsDeterministic() {
        let a = GameRNG(seed: 20261107), b = GameRNG(seed: 20261107)
        for _ in 0..<20 { XCTAssertEqual(a.double(in: 0...1), b.double(in: 0...1)) }
    }

    func testIntStaysInRange() {
        let r = GameRNG(seed: 1)
        for _ in 0..<500 { XCTAssertTrue((0..<5).contains(r.int(0..<5))) }
    }
}
