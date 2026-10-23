#if canImport(UIKit)
import AVFoundation

/// The single, soft completion gong of neuro drills. Synthesized locally (no asset, no download): a low fundamental
/// with two quiet partials, 10 ms attack, exponential decay, ≈ 1.8 s, peak ≈ −14 dBFS.
///
/// Audio session `.ambient`: respects the ring/silent switch and the system volume, mixes with other audio,
/// never interrupts it. If audio is unavailable (interruption, other app owns the route) the gong is skipped —
/// it is never retried or repeated.
///
/// Played with `AVAudioPlayer` from an in-memory WAV. (An `AVAudioEngine`/`AVAudioPlayerNode` graph raised an
/// uncatchable Objective-C exception — "player did not see an IO cycle" — when the audio output delivered no render
/// cycle in time; `AVAudioPlayer.play()` just returns false in that case.)
@MainActor
final class CompletionGongPlayer: NSObject, AVAudioPlayerDelegate {
    static let sampleRate = 44_100.0
    private var player: AVAudioPlayer?
    private(set) var playCount = 0

    /// Builds the sound and the player ahead of time, so the gong starts with little latency.
    func prepare() {
        guard player == nil else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        player = try? AVAudioPlayer(data: Self.wavData(Self.makeGongSamples()), fileTypeHint: AVFileType.wav.rawValue)
        player?.delegate = self
        player?.prepareToPlay()
    }

    /// Plays the gong once. Further calls do nothing.
    func playOnce() {
        guard playCount == 0 else { return }
        playCount += 1
        prepare()
        guard let player else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            // Audio not available right now: the session still completes; no retry, no second signal.
            return
        }
        if !player.play() { deactivate() }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.deactivate() }
    }

    private func deactivate() {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    /// Mono float samples in −1…1 (≈ 1.8 s).
    static func makeGongSamples() -> [Float] {
        let rate = sampleRate
        let frames = Int(rate * 1.8)
        // Fundamental 196 Hz (G3) with soft, slightly detuned partials; no high, shrill components.
        let partials: [(freq: Double, gain: Double, decay: Double)] = [(196, 1.0, 0.75), (393.2, 0.30, 0.45), (589.0, 0.12, 0.30)]
        let peak = 0.2
        return (0..<frames).map { i in
            let t = Double(i) / rate
            let attack = min(1, t / 0.010)
            var v = 0.0
            for p in partials { v += p.gain * exp(-t / p.decay) * sin(2 * .pi * p.freq * t) }
            return Float(peak * attack * v / 1.42)
        }
    }

    /// 16-bit PCM mono WAV container for the samples.
    static func wavData(_ samples: [Float]) -> Data {
        var d = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        let bytes = UInt32(samples.count * 2)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(1)
        u32(UInt32(sampleRate)); u32(UInt32(sampleRate) * 2); u16(2); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        for s in samples { u16(UInt16(bitPattern: Int16((max(-1, min(1, s)) * 32_767).rounded()))) }
        return d
    }
}
#endif
