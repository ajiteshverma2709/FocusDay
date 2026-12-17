import AVFoundation
import AppKit
import Foundation

final class AmbientAudioEngine {
    static let shared = AmbientAudioEngine()

    private var engine: AVAudioEngine?
    private var sourceNode: AVAudioSourceNode?
    private var customPlayer: AVAudioPlayer?

    private var currentSound: AmbientSound = .off
    private var volume: Float = 0.45

    // DSP state (accessed on audio render thread)
    private var sampleIndex: UInt64 = 0
    private var brownState: Float = 0
    private var lpState: Float = 0
    private var rainDropEnv: Float = 0
    private var rngState: UInt64 = 0x123456789ABCDEF

    private init() {}

    func configure(sound: AmbientSound, volume: Float, customAudioPath: String?) {
        self.volume = max(0, min(1, volume))
        if currentSound == sound && sound != .customAudio {
            engine?.mainMixerNode.outputVolume = self.volume
            return
        }

        stopAll()
        currentSound = sound

        switch sound {
        case .off:
            break
        case .customAudio:
            guard let path = customAudioPath, FileManager.default.fileExists(atPath: path) else { return }
            let url = URL(fileURLWithPath: path)
            if let player = try? AVAudioPlayer(contentsOf: url) {
                player.numberOfLoops = -1
                player.volume = self.volume
                player.prepareToPlay()
                player.play()
                customPlayer = player
            }
        case .lofiPad, .softRain, .brownNoise, .forestBreeze:
            startSynthesized(sound: sound)
        }
    }

    func setVolume(_ volume: Float) {
        self.volume = max(0, min(1, volume))
        engine?.mainMixerNode.outputVolume = self.volume
        customPlayer?.volume = self.volume
    }

    func stopAll() {
        engine?.stop()
        engine = nil
        sourceNode = nil
        customPlayer?.stop()
        customPlayer = nil
    }

    func playCompletionChime() {
        if let sound = NSSound(named: NSSound.Name("Glass")) {
            sound.play()
        } else {
            NSSound.beep()
        }
    }

    private func startSynthesized(sound: AmbientSound) {
        let eng = AVAudioEngine()
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 2)!
        let sr: Float = 44100.0

        let node = AVAudioSourceNode { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let frames = Int(frameCount)

            for frame in 0..<frames {
                let sample = self.nextSample(for: sound, sampleRate: sr)
                for buf in ablPointer {
                    if let ptr = buf.mData?.assumingMemoryBound(to: Float.self) {
                        ptr[frame] = sample
                    }
                }
            }
            return noErr
        }

        eng.attach(node)
        eng.connect(node, to: eng.mainMixerNode, format: format)
        eng.mainMixerNode.outputVolume = volume

        do {
            try eng.start()
            engine = eng
            sourceNode = node
        } catch {
            engine = nil
            sourceNode = nil
        }
    }

    private func nextWhiteNoise() -> Float {
        // Fast xorshift64* PRNG
        rngState ^= rngState >> 12
        rngState ^= rngState << 25
        rngState ^= rngState >> 27
        let val = rngState &* 0x2545F4914F6CDD1D
        let normalized = Float(val & 0xFFFFFF) / Float(0xFFFFFF)
        return (normalized * 2.0) - 1.0
    }

    private func nextSample(for sound: AmbientSound, sampleRate sr: Float) -> Float {
        let idx = sampleIndex
        sampleIndex &+= 1
        let t = Float(idx) / sr

        switch sound {
        case .off, .customAudio:
            return 0

        case .brownNoise:
            let white = nextWhiteNoise()
            brownState = (brownState + 0.02 * white) / 1.02
            return brownState * 1.8

        case .softRain:
            let white = nextWhiteNoise()
            // Warm filtered rain bed
            lpState = lpState + 0.09 * (white - lpState)
            // Occasional gentle droplet shimmer
            if (idx % 2300) == 0 && nextWhiteNoise() > 0.45 {
                rainDropEnv = 0.25
            }
            rainDropEnv *= 0.996
            let drop = white * rainDropEnv * 0.35
            return (lpState * 0.42) + drop

        case .forestBreeze:
            let white = nextWhiteNoise()
            // Slow breathing wind modulation (~0.12 Hz)
            let windMod = 0.45 + 0.35 * sinf(2.0 * .pi * 0.12 * t)
            lpState = lpState + 0.035 * (white - lpState)
            return lpState * windMod * 1.2

        case .lofiPad:
            // Peaceful slow 4-chord progression (Cmaj7 -> Am7 -> Fmaj7 -> G6), 4s per chord
            let chordIndex = Int(t / 4.0) % 4
            let chords: [[Float]] = [
                [261.63, 329.63, 392.00, 493.88], // Cmaj7
                [220.00, 261.63, 329.63, 392.00], // Am7
                [174.61, 220.00, 261.63, 329.63], // Fmaj7
                [196.00, 246.94, 293.66, 329.63]  // G6
            ]
            let freqs = chords[chordIndex]
            let localT = t.truncatingRemainder(dividingBy: 4.0)
            // Smooth crossfade envelope at chord boundaries
            let env = min(1.0, localT / 0.6) * min(1.0, (4.0 - localT) / 0.6)

            var mix: Float = 0
            for (i, f) in freqs.enumerated() {
                let detune = 1.0 + (Float(i) - 1.5) * 0.0015
                mix += sinf(2.0 * .pi * f * detune * t) * 0.14
                mix += sinf(2.0 * .pi * (f * 0.5) * t) * 0.06 // warm sub-octave
            }
            // Subtle tape hiss warmth
            let hiss = nextWhiteNoise() * 0.004
            return (mix * env * 0.55) + hiss
        }
    }
}
