import AVFoundation

/// Plays the synthesized effects. All player access happens on one background queue,
/// so sound never holds up a frame.
enum Audio {
    private static let queue = DispatchQueue(label: "audio", qos: .userInitiated)
    private static var players: [SoundEffect: [AVAudioPlayer]] = [:]
    private static var next: [SoundEffect: Int] = [:]

    /// Call once at launch.
    static func prepare() {
        queue.async {
            // Ambient: obeys the silent switch and mixes with the player's own music.
            try? AVAudioSession.sharedInstance().setCategory(.ambient)
            for e in SoundEffect.allCases {
                let wav = SoundSynth.wav(for: e)
                // Two copies, so a quick repeat doesn't cut off the first.
                players[e] = (0..<2).compactMap { _ in
                    let p = try? AVAudioPlayer(data: wav)
                    p?.volume = 0.8
                    p?.prepareToPlay()
                    return p
                }
            }
        }
    }

    static func play(_ e: SoundEffect) {
        guard Store.soundOn else { return }
        queue.async {
            guard let ps = players[e], !ps.isEmpty else { return }
            let i = next[e, default: 0] % ps.count
            next[e] = i + 1
            ps[i].currentTime = 0
            ps[i].play()
        }
    }
}
