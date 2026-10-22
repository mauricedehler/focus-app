#if canImport(UIKit)
import AVFoundation

/// The single, soft completion gong of neuro drills. Synthesized locally (no asset, no download): a low fundamental
/// with two quiet partials, 10 ms attack, exponential decay, ≈ 1.8 s, peak ≈ −14 dBFS.
///
/// Audio session `.ambient`: respects the ring/silent switch and the system volume, mixes with other audio,
/// never interrupts it. If audio is unavailable (interruption, other app owns the route) the gong is skipped —
/// it is never retried or repeated.
@MainActor
final class CompletionGongPlayer {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffer: AVAudioPCMBuffer?
    private(set) var playCount = 0

    init() {
        engine.attach(player)
    }

    /// Builds the buffer and connects the graph ahead of time, so the gong starts with little latency.
    func prepare() {
        guard buffer == nil else { return }
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        buffer = Self.makeGong(format: format)
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
    }

    /// Plays the gong once. Further calls do nothing.
    func playOnce() {
        guard playCount == 0 else { return }
        playCount += 1
        prepare()
        guard let buffer else { return }
        do {
            try AVAudioSession.sharedInstance().setActive(true)
            if !engine.isRunning { try engine.start() }
            player.scheduleBuffer(buffer, at: nil, options: []) { [weak self] in
                Task { @MainActor in self?.finish() }
            }
            player.play()
        } catch {
            // Audio not available right now: the session still completes; no retry, no second signal.
        }
    }

    private func finish() {
        player.stop()
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    static func makeGong(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let rate = format.sampleRate
        let frames = AVAudioFrameCount(rate * 1.8)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let data = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        // Fundamental 196 Hz (G3) with soft, slightly detuned partials; no high, shrill components.
        let partials: [(freq: Double, gain: Double, decay: Double)] = [(196, 1.0, 0.75), (393.2, 0.30, 0.45), (589.0, 0.12, 0.30)]
        let peak = 0.2
        for i in 0..<Int(frames) {
            let t = Double(i) / rate
            let attack = min(1, t / 0.010)
            var v = 0.0
            for p in partials { v += p.gain * exp(-t / p.decay) * sin(2 * .pi * p.freq * t) }
            data[i] = Float(peak * attack * v / 1.42)
        }
        return buffer
    }
}
#endif
