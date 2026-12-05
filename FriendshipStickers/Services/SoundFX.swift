import AVFoundation

/// Tiny sound-effects player. All sounds are synthesized by `SoundSynth` on a background
/// thread at launch and kept as prepared `AVAudioPlayer`s (a small pool per sound so rapid
/// repeats overlap). Uses the `.ambient` session: respects the silent switch and mixes
/// with other audio. Every call is a no-op until preloading finishes.
@MainActor
enum SoundFX {
    enum Sound: CaseIterable {
        case crinkle, rip, whoosh, pop, chime, fanfare, shutter, thunk

        fileprivate var poolSize: Int {
            switch self {
            case .crinkle: 4
            case .pop: 3
            default: 1
            }
        }

        /// Linear gain; keep everything gentle.
        fileprivate var volume: Float {
            switch self {
            case .crinkle: 0.45
            case .rip: 0.8
            case .whoosh: 0.55
            case .pop: 0.6
            case .chime: 0.7
            case .fanfare: 0.8
            case .shutter: 0.6
            case .thunk: 0.7
            }
        }
    }

    private static var pools: [Sound: [AVAudioPlayer]] = [:]
    private static var cursor: [Sound: Int] = [:]
    private static var started = false
    private static var lastPlayed: [Sound: TimeInterval] = [:]

    /// Synthesizes and prepares every sound. Safe to call repeatedly.
    static func preload() {
        guard !started else { return }
        started = true
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        Task.detached(priority: .userInitiated) {
            var data: [Sound: [Data]] = [:]
            for s in Sound.allCases {
                data[s] = (0..<s.poolSize).map { k in SoundSynth.wav(Self.render(s, variant: k)) }
            }
            let ready = data
            await MainActor.run {
                for (s, blobs) in ready {
                    pools[s] = blobs.compactMap { blob in
                        let p = try? AVAudioPlayer(data: blob)
                        p?.volume = s.volume
                        p?.enableRate = true
                        p?.prepareToPlay()
                        return p
                    }
                }
            }
        }
    }

    /// Plays a sound. `pitch` is a playback-rate multiplier (0.5...2) for small variations.
    static func play(_ sound: Sound, pitch: Float = 1, volume: Float = 1) {
        guard let pool = pools[sound], !pool.isEmpty else { return }
        // Throttle the rapid-fire crinkle so a fast drag doesn't turn into static.
        let now = ProcessInfo.processInfo.systemUptime
        if sound == .crinkle, now - (lastPlayed[sound] ?? 0) < 0.035 { return }
        lastPlayed[sound] = now
        let i = (cursor[sound] ?? 0) % pool.count
        cursor[sound] = i + 1
        let p = pool[i]
        p.rate = max(0.5, min(2, pitch))
        p.volume = sound.volume * volume
        p.currentTime = 0
        p.play()
    }

    nonisolated private static func render(_ s: Sound, variant k: Int) -> [Float] {
        switch s {
        case .crinkle: SoundSynth.crinkle(seed: UInt64(k + 1))
        case .rip: SoundSynth.rip()
        case .whoosh: SoundSynth.whoosh()
        case .pop: SoundSynth.pop()
        case .chime: SoundSynth.chime()
        case .fanfare: SoundSynth.fanfare()
        case .shutter: SoundSynth.shutter()
        case .thunk: SoundSynth.thunk()
        }
    }
}
