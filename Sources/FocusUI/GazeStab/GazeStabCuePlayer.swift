#if canImport(UIKit)
import AVFoundation
import FocusCore

/// Short orientation tones of Blickstabilisation, synthesized locally (no asset, no voice): stereo 16-bit PCM in memory.
/// Each cue is triggered by the session engine at its planned active training time (no timer of its own), so the audio
/// follows pauses exactly and cannot drift.
///
/// - left / right: the same soft tone, accented on the left / right channel (only audible as a side with headphones or
///   stereo speakers; in mono both sound the same – the beat stays usable).
/// - up / down: two pitches (higher = up, lower = down), centred – distinguishable in mono too.
/// - phaseChange: one short, soft two-note tone (self-paced mode).
///
/// Same audio approach as `CompletionGongPlayer` (`AVAudioPlayer`, session `.ambient`, mixes with other audio, respects
/// the silent switch); an `AVAudioEngine` graph was avoided because it raised an uncatchable exception when the output
/// delivered no render cycle. If audio is unavailable, cues are skipped silently and `outputUnavailable` is set.
@MainActor
final class GazeStabCuePlayer {
    static let sampleRate = 44_100.0
    private var players: [GazeStabAudioCue: AVAudioPlayer] = [:]
    private(set) var outputUnavailable = false
    private(set) var playedCues = 0
    private var active = false

    /// Builds all players ahead of time (low latency for the first cue).
    func prepare(for mode: GazeStabAudioMode) {
        guard players.isEmpty else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        let cues: [GazeStabAudioCue] = mode == .guided ? [.left, .right, .up, .down] : [.phaseChange]
        for cue in cues {
            guard let samples = Self.samples(cue),
                  let p = try? AVAudioPlayer(data: Self.wavData(left: samples.left, right: samples.right),
                                             fileTypeHint: AVFileType.wav.rawValue) else { outputUnavailable = true; continue }
            p.prepareToPlay()
            players[cue] = p
        }
    }

    /// Output has at least two channels (headphones, stereo speakers). Informational only.
    var isStereoOutput: Bool { AVAudioSession.sharedInstance().outputNumberOfChannels >= 2 }

    func play(_ cue: GazeStabAudioCue) {
        guard let p = players[cue] else { return }
        if !active {
            do { try AVAudioSession.sharedInstance().setActive(true); active = true } catch { outputUnavailable = true; return }
        }
        p.currentTime = 0
        if p.play() { playedCues += 1 } else { outputUnavailable = true }
    }

    /// Pause / abort / end: silence immediately (cues are short; nothing is resumed – the next cue follows the plan).
    func stopAll() {
        for p in players.values where p.isPlaying { p.stop() }
    }

    /// Releases the audio session (not at a regular end – the completion gong deactivates it after playing).
    func deactivate() {
        stopAll()
        guard active else { return }
        active = false
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }

    /// Left / right channel samples of a cue (synthesis lives in FocusCore: `GazeStabCueSound`, tested there).
    static func samples(_ cue: GazeStabAudioCue) -> (left: [Float], right: [Float])? {
        GazeStabCueSound.samples(cue, sampleRate: sampleRate)
    }

    /// 16-bit PCM stereo WAV container.
    static func wavData(left: [Float], right: [Float]) -> Data {
        let frames = min(left.count, right.count)
        var d = Data()
        func u32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { d.append(contentsOf: $0) } }
        func s16(_ s: Float) { u16(UInt16(bitPattern: Int16((max(-1, min(1, s)) * 32_767).rounded()))) }
        let bytes = UInt32(frames * 4)
        d.append(contentsOf: Array("RIFF".utf8)); u32(36 + bytes); d.append(contentsOf: Array("WAVE".utf8))
        d.append(contentsOf: Array("fmt ".utf8)); u32(16); u16(1); u16(2)
        u32(UInt32(sampleRate)); u32(UInt32(sampleRate) * 4); u16(4); u16(16)
        d.append(contentsOf: Array("data".utf8)); u32(bytes)
        for i in 0..<frames { s16(left[i]); s16(right[i]) }
        return d
    }
}
#endif
