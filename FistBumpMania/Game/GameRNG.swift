import Foundation
import CoreGraphics

/// Small deterministic generator (for the Daily Challenge seed).
struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}

/// Game randomness: seeded when a seed is given, otherwise system random.
final class GameRNG {
    private var seeded: SplitMix64?
    private var system = SystemRandomNumberGenerator()

    init(seed: UInt64? = nil) {
        if let seed { seeded = SplitMix64(state: seed) }
    }

    func double(in r: ClosedRange<Double>) -> Double {
        if seeded != nil {
            // Spelled out (not Double.random) so a seed means the same run on every iOS version.
            let unit = Double(seeded!.next() >> 11) * 0x1p-53
            return r.lowerBound + unit * (r.upperBound - r.lowerBound)
        }
        return Double.random(in: r, using: &system)
    }

    func cgfloat(in r: ClosedRange<CGFloat>) -> CGFloat {
        CGFloat(double(in: Double(r.lowerBound)...Double(r.upperBound)))
    }

    func int(_ r: Range<Int>) -> Int {
        Int(double(in: Double(r.lowerBound)...Double(r.upperBound) - 0.0001))
    }

    func chance(_ p: Double) -> Bool { double(in: 0...1) < p }
}
