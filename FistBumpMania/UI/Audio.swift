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

    // MARK: - Music

    /// Rendering a track takes a moment, so it has its own queue and never delays an effect.
    private static let musicQueue = DispatchQueue(label: "music", qos: .utility)
    private static var musicPlayers: [MusicTrack: AVAudioPlayer] = [:]
    private static var current: MusicTrack?
    private static let musicVolume: Float = 0.35

    /// Switches to a track. Does nothing if it is already playing.
    static func music(_ track: MusicTrack) {
        musicQueue.async {
            current = track
            musicPlayers.values.forEach { $0.rate = 1 }
            updateMusic()
        }
    }

    /// Call after the music setting changes, or when the app comes back to the front.
    static func refreshMusic() {
        musicQueue.async { updateMusic() }
    }

    /// Fever plays the music a little faster.
    static func hurryMusic(_ on: Bool) {
        musicQueue.async { musicPlayers.values.forEach { $0.rate = on ? 1.12 : 1 } }
    }

    private static func updateMusic() {
        // Leave the player's own music or podcast alone.
        let allowed = Store.musicOn && !AVAudioSession.sharedInstance().secondaryAudioShouldBeSilencedHint
        for (t, p) in musicPlayers where p.isPlaying && (!allowed || t != current) { p.pause() }
        guard allowed, let track = current else { return }
        if musicPlayers[track] == nil {
            let p = try? AVAudioPlayer(data: MusicSynth.wav(for: track))
            p?.numberOfLoops = -1
            p?.enableRate = true
            p?.volume = musicVolume
            musicPlayers[track] = p
        }
        guard let p = musicPlayers[track], !p.isPlaying else { return }
        p.play()
    }
}
