import XCTest
@testable import FistBumpMania

final class DifficultyTests: XCTestCase {
    /// Seconds from the start of the wind-up until the punch lands mid-screen, roughly.
    private func warning(_ level: Int) -> Double {
        let r = Difficulty.rally(level: level)
        return Difficulty.windup(r.level) * r.profile.windupScale
            + 130 / Double(Difficulty.speed(r.level) * r.profile.speedScale)
    }

    func testStartsGently() {
        XCTAssertGreaterThan(warning(1), 0.9)
        XCTAssertEqual(Difficulty.rally(level: 1).profile.name, "ROOKIE")
    }

    func testNoSuddenJumps() {
        for level in 1...60 {
            XCTAssertGreaterThan(warning(level + 1), warning(level) * 0.72, "level \(level + 1) is a wall")
        }
    }

    func testTheSameOpponentIsHarderNextTime() {
        for level in 1...45 where warning(level) > 0.3 {
            XCTAssertLessThan(warning(level + 15), warning(level), "level \(level)")
        }
    }

    func testStaysHumanlyPossible() {
        for level in 1...300 { XCTAssertGreaterThan(warning(level), 0.3, "level \(level)") }
    }
}

final class MusicTests: XCTestCase {
    func testPatternsLineUp() {
        for t in MusicTrack.allCases { XCTAssertTrue(MusicSynth.patternsAreValid(t), t.rawValue) }
        XCTAssertEqual(MusicSynth.notes("x--.2-.-").map(\.at), [0, 4])
        XCTAssertEqual(MusicSynth.notes("x--.2-.-").map(\.steps), [3, 2])
    }

    func testTracksAreAudibleAndLoopCleanly() {
        for t in MusicTrack.allCases {
            let s = MusicSynth.samples(for: t)
            XCTAssertEqual(Double(s.count) / MusicSynth.sampleRate, MusicSynth.length(t), accuracy: 0.001)
            let peak = s.map(abs).max() ?? 0
            XCTAssertGreaterThan(peak, 0.3, t.rawValue)
            XCTAssertLessThan(peak, 0.97, "\(t) distorts")
            XCTAssertLessThan(abs(s[0] - s[s.count - 1]), 0.1, "\(t) clicks where it loops")
        }
    }
}
