import Foundation

/// Procedural sound design: every effect is synthesized from noise and sine waves at launch,
/// so the app ships no audio assets. Output is 16-bit mono WAV `Data` for `AVAudioPlayer`.
enum SoundSynth {
    static let sampleRate: Double = 44_100

    // MARK: Effects

    /// A few milliseconds of crackly foil: sparse clicks through a bright band-pass.
    static func crinkle(seed: UInt64) -> [Float] {
        var rng = SeededRNG(seed: seed)
        let n = samples(0.07)
        var out = [Float](repeating: 0, count: n)
        var bp = BandPass(center: 4200 + Double(seed % 5) * 500, q: 1.2)
        for i in 0..<n {
            let t = Double(i) / Double(n)
            // Crackle: mostly silence, occasional sharp impulses, plus a bed of hiss.
            let crack: Float = rng.unit() < 0.06 ? rng.signed() * 1.0 : 0
            let hiss = rng.signed() * 0.25
            let env = Float(exp(-t * 4) * min(1, t * 40))
            out[i] = bp.process(crack + hiss) * env
        }
        return normalize(out, peak: 0.5)
    }

    /// The final yank: a 0.4s tearing burst, dense crackle with a falling cutoff.
    static func rip() -> [Float] {
        var rng = SeededRNG(seed: 7)
        let n = samples(0.42)
        var out = [Float](repeating: 0, count: n)
        var lp = OnePole()
        var hp = OnePole()
        for i in 0..<n {
            let t = Double(i) / Double(n)
            let density = 0.35 * (1 - t) + 0.05
            let crack: Float = rng.unit() < Float(density) ? rng.signed() : 0
            let x = crack * 0.9 + rng.signed() * 0.35
            let cutoff = 9000 - 6500 * t
            let low = lp.lowpass(x, cutoff: cutoff)
            let bright = low - hp.lowpass(low, cutoff: 600) // remove rumble
            let env = Float(min(1, t * 60) * pow(1 - t, 1.6))
            out[i] = bright * env
        }
        return normalize(out, peak: 0.6)
    }

    /// Soft air whoosh for the fan-out: noise through a band-pass sweeping up and back.
    static func whoosh() -> [Float] {
        var rng = SeededRNG(seed: 11)
        let n = samples(0.5)
        var out = [Float](repeating: 0, count: n)
        var bp = BandPass(center: 500, q: 0.9)
        for i in 0..<n {
            let t = Double(i) / Double(n)
            let bell = sin(.pi * t)
            bp.setCenter(400 + 1800 * bell)
            let env = Float(pow(bell, 1.5))
            out[i] = bp.process(rng.signed()) * env
        }
        return normalize(out, peak: 0.4)
    }

    /// Short bubbly pop for each card flip: pitch-dropping sine with a click.
    static func pop() -> [Float] {
        let n = samples(0.09)
        var out = [Float](repeating: 0, count: n)
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / sampleRate
            let f = 320 + 700 * exp(-t * 60)
            phase += 2 * .pi * f / sampleRate
            let env = exp(-t * 45) * min(1, t * 2000)
            out[i] = Float(sin(phase) * env)
        }
        return normalize(out, peak: 0.45)
    }

    /// Bright bell arpeggio (C6 E6 G6 C7) for a rare/holo pull.
    static func chime() -> [Float] {
        var out = [Float](repeating: 0, count: samples(1.1))
        let notes: [Double] = [1046.5, 1318.5, 1568.0, 2093.0]
        for (k, f) in notes.enumerated() {
            addBell(&out, at: 0.07 * Double(k), freq: f, decay: 5, amp: 0.5)
        }
        return normalize(out, peak: 0.45)
    }

    /// Legendary fanfare: a rising major arpeggio over a warm swelling chord,
    /// topped with a twinkly sparkle tail.
    static func fanfare() -> [Float] {
        let dur = 1.9
        var out = [Float](repeating: 0, count: samples(dur))
        // Warm chord pad (C5 E5 G5) swelling in.
        for f in [523.25, 659.25, 783.99] {
            addPad(&out, freq: f, attack: 0.25, length: 1.6, amp: 0.16)
        }
        // Fast rising arpeggio.
        let arp: [Double] = [523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0, 2093.0]
        for (k, f) in arp.enumerated() {
            addBell(&out, at: 0.06 * Double(k), freq: f, decay: 4, amp: 0.45)
        }
        // Final hit: high C chord.
        for f in [1046.5, 1318.5, 1568.0, 2093.0] {
            addBell(&out, at: 0.48, freq: f, decay: 2.2, amp: 0.3)
        }
        // Sparkle tail: random high pings.
        var rng = SeededRNG(seed: 23)
        let sparkleNotes: [Double] = [2637, 3136, 3520, 4186, 2349]
        for k in 0..<14 {
            let at = 0.55 + Double(k) * 0.07 + Double(rng.unit()) * 0.04
            let f = sparkleNotes[Int(rng.unit() * Float(sparkleNotes.count)) % sparkleNotes.count]
            addBell(&out, at: at, freq: f, decay: 14, amp: 0.18 * (1 - Double(k) / 16))
        }
        return normalize(out, peak: 0.55)
    }

    /// Mechanical double click (for photo-library imports; the camera plays its own shutter).
    static func shutter() -> [Float] {
        var rng = SeededRNG(seed: 31)
        var out = [Float](repeating: 0, count: samples(0.14))
        var bp = BandPass(center: 2500, q: 1.5)
        for (at, amp) in [(0.0, 1.0), (0.075, 0.7)] {
            let start = samples(at)
            for i in 0..<samples(0.03) where start + i < out.count {
                let t = Double(i) / sampleRate
                let env = exp(-t * 180)
                out[start + i] += bp.process(rng.signed()) * Float(env * amp)
            }
        }
        return normalize(out, peak: 0.4)
    }

    /// Soft low thunk for a sticker landing.
    static func thunk() -> [Float] {
        var rng = SeededRNG(seed: 41)
        let n = samples(0.16)
        var out = [Float](repeating: 0, count: n)
        var lp = OnePole()
        var phase = 0.0
        for i in 0..<n {
            let t = Double(i) / sampleRate
            let f = 70 + 110 * exp(-t * 30)
            phase += 2 * .pi * f / sampleRate
            let body = sin(phase) * exp(-t * 22)
            let tap = Double(lp.lowpass(rng.signed(), cutoff: 1200)) * exp(-t * 120) * 0.5
            out[i] = Float((body + tap) * min(1, t * 1500))
        }
        return normalize(out, peak: 0.5)
    }

    // MARK: Building blocks

    private static func samples(_ seconds: Double) -> Int { Int(seconds * sampleRate) }

    private static func addBell(_ out: inout [Float], at: Double, freq: Double, decay: Double, amp: Double) {
        let start = samples(at)
        let len = min(out.count - start, samples(6 / decay))
        guard len > 0 else { return }
        for i in 0..<len {
            let t = Double(i) / sampleRate
            let env = exp(-t * decay) * min(1, t * 800)
            // Fundamental + a quieter inharmonic partial gives a glassy bell.
            let s = sin(2 * .pi * freq * t) + 0.3 * sin(2 * .pi * freq * 2.76 * t) * exp(-t * decay * 2)
            out[start + i] += Float(s * env * amp)
        }
    }

    private static func addPad(_ out: inout [Float], freq: Double, attack: Double, length: Double, amp: Double) {
        let len = min(out.count, samples(length))
        for i in 0..<len {
            let t = Double(i) / sampleRate
            let env = min(1, t / attack) * max(0, 1 - max(0, t - attack) / (length - attack))
            let vib = 1 + 0.004 * sin(2 * .pi * 5.5 * t)
            let s = sin(2 * .pi * freq * vib * t) + 0.25 * sin(4 * .pi * freq * t)
            out[i] += Float(s * env * amp)
        }
    }

    private static func normalize(_ x: [Float], peak: Float) -> [Float] {
        let m = x.reduce(0) { max($0, abs($1)) }
        guard m > 0 else { return x }
        let g = peak / m
        // Tiny fade-out to avoid a click at the end.
        let fade = min(x.count, 220)
        return x.enumerated().map { i, v in
            let tail = i >= x.count - fade ? Float(x.count - i) / Float(fade) : 1
            return v * g * tail
        }
    }

    // MARK: WAV encoding

    static func wav(_ samples: [Float]) -> Data {
        var d = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let sr = UInt32(sampleRate)
        let dataBytes = UInt32(samples.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + dataBytes)
        d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1); u32(sr); u32(sr * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(dataBytes)
        d.reserveCapacity(d.count + Int(dataBytes))
        for s in samples {
            let v = Int16(max(-1, min(1, s)) * Float(Int16.max))
            u16(UInt16(bitPattern: v))
        }
        return d
    }
}

// MARK: - DSP helpers

private struct SeededRNG {
    var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 | 1 }
    mutating func next() -> UInt64 {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return state
    }
    /// 0...1
    mutating func unit() -> Float { Float(next() >> 40) / Float(1 << 24) }
    /// -1...1
    mutating func signed() -> Float { unit() * 2 - 1 }
}

private struct OnePole {
    var z: Float = 0
    mutating func lowpass(_ x: Float, cutoff: Double) -> Float {
        let a = Float(1 - exp(-2 * .pi * cutoff / SoundSynth.sampleRate))
        z += a * (x - z)
        return z
    }
}

/// RBJ band-pass biquad (constant 0 dB peak gain).
private struct BandPass {
    private var b0: Float = 0, b2: Float = 0, a1: Float = 0, a2: Float = 0
    private var x1: Float = 0, x2: Float = 0, y1: Float = 0, y2: Float = 0
    private let q: Double

    init(center: Double, q: Double) {
        self.q = q
        setCenter(center)
    }

    mutating func setCenter(_ f: Double) {
        let w = 2 * Double.pi * f / SoundSynth.sampleRate
        let alpha = sin(w) / (2 * q)
        let a0 = 1 + alpha
        b0 = Float(alpha / a0); b2 = Float(-alpha / a0)
        a1 = Float(-2 * cos(w) / a0); a2 = Float((1 - alpha) / a0)
    }

    mutating func process(_ x: Float) -> Float {
        let y = b0 * x + b2 * x2 - a1 * y1 - a2 * y2
        x2 = x1; x1 = x; y2 = y1; y1 = y
        return y
    }
}
