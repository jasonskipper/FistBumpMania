import AVFoundation
import XCTest
@testable import FistBumpMania

final class SoundTests: XCTestCase {
    func testEverySoundIsAudibleAndClean() {
        for e in SoundEffect.allCases {
            let s = SoundSynth.samples(for: e)
            let peak = s.map(abs).max() ?? 0
            XCTAssertGreaterThan(peak, 0.05, "\(e) is silent")
            XCTAssertLessThanOrEqual(peak, 1, "\(e) clips")
            XCTAssertFalse(s.contains { $0.isNaN }, "\(e)")
            XCTAssertLessThan(abs(s.last ?? 1), 0.02, "\(e) ends with a click")
            XCTAssertLessThan(Double(s.count) / SoundSynth.sampleRate, 1.5, "\(e) is too long")
        }
    }

    func testPlayersAcceptTheAudio() throws {
        for e in SoundEffect.allCases {
            let p = try AVAudioPlayer(data: SoundSynth.wav(for: e))
            XCTAssertGreaterThan(p.duration, 0.03, "\(e)")
        }
    }

    func testBetterBumpsHaveTheirOwnSound() {
        XCTAssertEqual(Set([Grade.weak, .good, .great, .perfect].map(SoundEffect.bump)).count, 4)
    }
}
