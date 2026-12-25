import Foundation

/// Background music, written as text patterns and rendered by `SoundSynth`,
/// so there are no audio files to license. Every track loops without a seam.
enum MusicTrack: String, CaseIterable {
    case menu, game, boss

    fileprivate var song: Song {
        switch self {
        case .menu: return .menu
        case .game: return .game
        case .boss: return .boss
        }
    }
}

/// One bar is 16 steps. In patterns, `.` is silence and `-` holds the note before it.
private struct Song {
    var bpm: Double
    /// One per bar: MIDI root and whether it is a minor chord.
    var chords: [(root: Int, minor: Bool)]
    /// Notes the lead can use, as MIDI numbers; patterns hold indexes into it.
    var scale: [Int]
    /// One pattern per bar.
    var lead: [String]
    var leadGain: Double
    var leadWave: SoundSynth.Wave
    // One-bar patterns, `x` = hit.
    var bass: String
    var kick: String
    var clap: String
    var hat: String
    /// Digits pick a chord note: 0 root, 1 third, 2 fifth, 3 octave.
    var arp: String
    var arpGain: Double

    static let menu = Song(
        bpm: 96,
        chords: [(53, false), (48, false), (45, true), (55, false), (53, false), (48, false), (50, true), (55, false)],
        scale: [72, 74, 76, 79, 81, 84, 86, 88],
        lead: ["4---....3---2---", "3-------........", "2---....3---4---", "1-------....1-2-",
               "4---....5---4---", "3-------....2---", "1---2---4---3---", "1---------......"],
        leadGain: 0.15, leadWave: .sine,
        bass: "x-----x---x-----", kick: "x.........x.....", clap: "............x...", hat: "....x.......x.x.",
        arp: "0.1.2.3.2.1.2.3.", arpGain: 0.09)

    static let game = Song(
        bpm: 122,
        chords: [(48, false), (43, false), (45, true), (41, false), (48, false), (43, false), (41, false), (43, false),
                 (45, true), (41, false), (48, false), (43, false), (48, false), (43, false), (41, false), (43, false)],
        scale: [72, 74, 76, 79, 81, 84, 86, 88],
        lead: ["2.2.3-..2.1.0-..", "1.1.3-..1-..0.1.", "0.0.2-..4-3-2-..", "4-..3-..2-1-0-..",
               "2.2.3-..2.1.0-..", "3.3.4-..3-..1.2.", "4.4.5-..4-3-4-..", "1-..1.2.3---....",
               "5---4-..2-..4-..", "4---3-..2-..0-..", "3-..2.3.5-..3-..", "3---1---....1.2.",
               "2.2.3-..2.1.0-..", "1.1.3-..5-..4.3.", "4-4-5-4-3-2-1-2-", "1-..3-..1-..1.2."],
        leadGain: 0.13, leadWave: .square,
        bass: "x..x..x.x..x..x.", kick: "x...x...x...x...", clap: "....x.......x...", hat: "..x...x...x...x.",
        arp: "0.2.3.2.1.2.3.2.", arpGain: 0.07)

    static let boss = Song(
        bpm: 138,
        chords: [(45, true), (45, true), (41, false), (43, false), (45, true), (45, true), (41, false), (40, false),
                 (50, true), (45, true), (41, false), (40, false), (50, true), (45, true), (41, false), (40, false)],
        scale: [69, 71, 72, 74, 76, 77, 80, 81, 83, 84],
        lead: ["0.0.2.0.4-..3.2.", "0.0.2.0.3-2-1-..", "2.2.3.2.5-..4.3.", "3-..1-..3-4-3-1-",
               "0.0.2.0.4-..3.2.", "0.0.2.0.7-..4-..", "5-4-3-2-3-..2-..", "1---....4-..1-..",
               "5---4-3-5-..4-3-", "4---2---....2.3.", "2---3---5---3---", "4---6---8-..6-..",
               "5-5-4-3-5-5-4-3-", "4-4-2-0-4-..7-..", "5-..4-..3-..2-..", "1-2-1-..4-..6-.."],
        leadGain: 0.13, leadWave: .square,
        bass: "x.xxx.x.x.xxx.x.", kick: "x..x..x.x..x..x.", clap: "....x.......x..x", hat: "x.x.x.x.x.x.x.x.",
        arp: "0.0.1.0.2.0.1.0.", arpGain: 0.08)
}

enum MusicSynth {
    static let sampleRate = 22_050.0   // plenty for these simple tones, at half the memory

    static func length(_ track: MusicTrack) -> Double {
        let s = track.song
        return Double(s.chords.count) * 4 * 60 / s.bpm
    }

    static func wav(for track: MusicTrack) -> Data {
        SoundSynth.wav(samples: samples(for: track), sampleRate: sampleRate)
    }

    static func samples(for track: MusicTrack) -> [Float] {
        SoundSynth.render(voices(for: track), sampleRate: sampleRate, loopLength: length(track))
    }

    static func voices(for track: MusicTrack) -> [SoundSynth.Voice] {
        typealias Voice = SoundSynth.Voice
        let s = track.song
        let step = 60 / s.bpm / 4
        func hz(_ midi: Int) -> Double { 440 * pow(2, Double(midi - 69) / 12) }
        var out: [Voice] = []

        for (bar, chord) in s.chords.enumerated() {
            let start = Double(bar * 16) * step
            let tones = [0, chord.minor ? 3 : 4, 7, 12].map { chord.root + $0 }
            let lead = s.lead[bar % s.lead.count]

            for n in notes(lead) {
                guard let i = n.symbol.wholeNumberValue else { continue }
                out.append(Voice(wave: s.leadWave, start: start + Double(n.at) * step, length: Double(n.steps) * step + 0.12,
                                 from: hz(s.scale[i]), to: hz(s.scale[i]), gain: s.leadGain, decay: 3))
            }
            for n in notes(s.arp) {
                guard let i = n.symbol.wholeNumberValue else { continue }
                out.append(Voice(wave: .triangle, start: start + Double(n.at) * step, length: 0.28,
                                 from: hz(tones[i] + 12), to: hz(tones[i] + 12), gain: s.arpGain))
            }
            for n in notes(s.bass) {
                // The triangle carries it on phone speakers, the sine adds weight on headphones.
                let at = start + Double(n.at) * step, length = Double(n.steps) * step + 0.1
                out.append(Voice(wave: .triangle, start: at, length: length, from: hz(chord.root), to: hz(chord.root), gain: 0.22, decay: 2.5))
                out.append(Voice(wave: .sine, start: at, length: length, from: hz(chord.root - 12), to: hz(chord.root - 12), gain: 0.2, decay: 2.5))
            }
            for n in notes(s.kick) {
                out.append(Voice(wave: .sine, start: start + Double(n.at) * step, length: 0.2, from: 150, to: 45, gain: 0.4, decay: 5))
            }
            for n in notes(s.clap) {
                out.append(Voice(wave: .noise, start: start + Double(n.at) * step, length: 0.14, from: 4000, to: 1800, gain: 0.2, decay: 5))
            }
            for n in notes(s.hat) {
                out.append(Voice(wave: .noise, start: start + Double(n.at) * step, length: 0.04, from: 9000, to: 9000, gain: 0.07, decay: 5))
            }
        }
        return out
    }

    /// Splits a pattern into notes.
    static func notes(_ pattern: String) -> [(symbol: Character, at: Int, steps: Int)] {
        var out: [(symbol: Character, at: Int, steps: Int)] = []
        var holding = false
        for (i, c) in pattern.enumerated() {
            if c == "-" {
                if holding { out[out.count - 1].steps += 1 }
            } else {
                holding = c != "."
                if holding { out.append((c, i, 1)) }
            }
        }
        return out
    }

    /// For tests: every pattern must be one full bar, with one lead pattern per chord.
    static func patternsAreValid(_ track: MusicTrack) -> Bool {
        let s = track.song
        let all = s.lead + [s.bass, s.kick, s.clap, s.hat, s.arp]
        return s.lead.count == s.chords.count && all.allSatisfy { $0.count == 16 }
            && s.lead.allSatisfy { notes($0).allSatisfy { n in n.symbol.wholeNumberValue.map(s.scale.indices.contains) ?? false } }
    }
}
