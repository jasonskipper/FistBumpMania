import Foundation

enum SoundEffect: String, CaseIterable {
    case tap, windup, punch, bumpWeak, bumpGood, bumpGreat, bumpPerfect
    case hurt, boom, dodge, pickup, powerup, comboUp, win, gameOver, buy, stomp, freeze, fever

    static func bump(_ g: Grade) -> SoundEffect {
        switch g {
        case .perfect: return .bumpPerfect
        case .great: return .bumpGreat
        case .good: return .bumpGood
        case .weak: return .bumpWeak
        }
    }
}

/// Builds every sound effect from simple waveforms, so there are no audio files to license.
/// To change a sound, edit its voices in `voices(for:)`.
enum SoundSynth {
    static let sampleRate = 44_100.0

    enum Wave { case sine, triangle, square, noise }

    struct Voice {
        var wave: Wave
        var start: Double = 0      // seconds
        var length: Double         // seconds
        var from: Double           // Hz (for noise: brightness)
        var to: Double             // Hz at the end
        var gain: Double
        var decay: Double = 4      // higher = dies away faster
    }

    static func voices(for e: SoundEffect) -> [Voice] {
        func thump(_ gain: Double) -> [Voice] {
            [Voice(wave: .sine, length: 0.22, from: 170, to: 45, gain: gain, decay: 5),
             Voice(wave: .noise, length: 0.06, from: 5000, to: 1200, gain: gain * 0.5, decay: 6)]
        }
        func notes(_ hz: [Double], step: Double, length: Double, gain: Double, wave: Wave = .triangle, at: Double = 0) -> [Voice] {
            hz.enumerated().map { i, f in
                Voice(wave: wave, start: at + Double(i) * step, length: length, from: f, to: f, gain: gain)
            }
        }
        switch e {
        case .tap: return notes([880], step: 0, length: 0.05, gain: 0.3)
        case .windup: return [Voice(wave: .triangle, length: 0.26, from: 170, to: 400, gain: 0.28, decay: 1)]
        case .punch: return [Voice(wave: .noise, length: 0.13, from: 700, to: 3500, gain: 0.35, decay: 3)]
        case .bumpWeak: return [Voice(wave: .sine, length: 0.16, from: 120, to: 60, gain: 0.6)]
        case .bumpGood: return thump(0.7) + notes([523], step: 0, length: 0.14, gain: 0.22, at: 0.02)
        case .bumpGreat: return thump(0.8) + notes([659, 880], step: 0.06, length: 0.18, gain: 0.25, at: 0.02)
        case .bumpPerfect: return thump(0.95) + notes([784, 1047, 1319, 1568], step: 0.05, length: 0.3, gain: 0.26, at: 0.02)
        case .hurt: return [Voice(wave: .square, length: 0.28, from: 240, to: 80, gain: 0.3, decay: 3)]
        case .boom: return [Voice(wave: .noise, length: 0.45, from: 2200, to: 150, gain: 0.8),
                            Voice(wave: .sine, length: 0.4, from: 110, to: 32, gain: 0.8)]
        case .dodge: return [Voice(wave: .noise, length: 0.16, from: 3000, to: 900, gain: 0.3, decay: 3)]
            + notes([659, 988], step: 0.07, length: 0.16, gain: 0.25, at: 0.05)
        case .pickup: return notes([988, 1319], step: 0.07, length: 0.16, gain: 0.3)
        case .powerup: return notes([523, 659, 784, 1047, 1319], step: 0.055, length: 0.2, gain: 0.28)
        case .comboUp: return notes([880, 1109, 1319], step: 0.045, length: 0.14, gain: 0.2)
        case .win: return notes([523, 659, 784], step: 0.12, length: 0.22, gain: 0.3)
            + notes([1047, 784, 1319], step: 0, length: 0.7, gain: 0.2, at: 0.36)
        case .gameOver: return notes([440, 370, 311, 220], step: 0.16, length: 0.32, gain: 0.3)
        case .stomp: return [Voice(wave: .sine, length: 0.35, from: 90, to: 30, gain: 0.95, decay: 3),
                             Voice(wave: .noise, length: 0.2, from: 900, to: 200, gain: 0.5)]
        case .freeze: return notes([2093, 1760, 1480, 1245], step: 0.05, length: 0.22, gain: 0.2, wave: .sine)
        case .fever: return notes([523, 659, 784, 1047, 1319, 1568, 2093], step: 0.05, length: 0.3, gain: 0.24)
            + [Voice(wave: .noise, length: 0.5, from: 300, to: 6000, gain: 0.2, decay: 1)]
        case .buy: return notes([1319, 1760, 2093], step: 0.06, length: 0.22, gain: 0.25)
        }
    }

    /// Mono samples in -1...1.
    static func samples(for e: SoundEffect) -> [Float] {
        render(voices(for: e), sampleRate: sampleRate)
    }

    static func wav(for e: SoundEffect) -> Data {
        wav(samples: samples(for: e), sampleRate: sampleRate)
    }

    /// Mixes voices. With a `loopLength` (seconds), notes that ring past the end carry on at the start.
    static func render(_ vs: [Voice], sampleRate: Double, loopLength: Double? = nil) -> [Float] {
        let total = vs.map { $0.start + $0.length }.max() ?? 0
        let count = loopLength.map { Int($0 * sampleRate) } ?? Int(total * sampleRate) + 1
        var out = [Double](repeating: 0, count: count)
        for v in vs {
            let n = Int(v.length * sampleRate)
            let offset = Int(v.start * sampleRate)
            let slides = v.from != v.to
            var hz = v.from
            var smoothing = 1 - exp(-2 * .pi * hz / sampleRate)
            var phase = 0.0
            var smoothed = 0.0
            var noise = SplitMix64(state: 42)
            for i in 0..<n {
                var at = offset + i
                if at >= count {
                    guard loopLength != nil else { break }
                    at %= count
                }
                let t = Double(i) / Double(n)
                if slides {
                    hz = v.from * pow(v.to / v.from, t)
                    if v.wave == .noise { smoothing = 1 - exp(-2 * .pi * hz / sampleRate) }
                }
                phase += hz / sampleRate
                let x = phase - floor(phase)
                let raw: Double
                switch v.wave {
                case .sine: raw = sin(2 * .pi * x)
                case .triangle: raw = 1 - 4 * abs(x - 0.5)
                case .square: raw = x < 0.5 ? 0.6 : -0.6
                case .noise:
                    let white = Double(noise.next() >> 11) * 0x1p-53 * 2 - 1
                    smoothed += smoothing * (white - smoothed)
                    raw = smoothed * 1.6
                }
                let attack = min(1, Double(i) / (0.003 * sampleRate))
                let release = min(1, Double(n - i) / (0.008 * sampleRate))
                out[at] += raw * v.gain * attack * release * exp(-v.decay * t)
            }
        }
        return out.map { Float(tanh($0)) }
    }

    /// 16-bit mono WAV file contents.
    static func wav(samples s: [Float], sampleRate: Double) -> Data {
        var d = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let bytes = UInt32(s.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes)
        d.append(contentsOf: Array("WAVEfmt ".utf8)); u32(16)
        u16(1); u16(1); u32(UInt32(sampleRate)); u32(UInt32(sampleRate) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        for v in s { u16(UInt16(bitPattern: Int16(max(-1, min(1, v)) * 32_767))) }
        return d
    }
}
