import AVFoundation
import os

/// Loud, low-latency sine-wave generator using AVAudioEngine with live pitch control.
/// Bypasses the iPhone silent switch via `.playback` audio session category.
final class AudioToneEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let stateLock = OSAllocatedUnfairLock(initialState: ToneState())
    private var sampleRate: Double = 44100.0

    private struct ToneState {
        var targetGain: Float = 0.0
        var currentGain: Float = 0.0
        var phase: Double = 0.0
        var phaseIncrement: Double = 2.0 * Double.pi * 720.0 / 44100.0
    }

    init(initialFrequency: Double = 720.0) {
        configureAudioSession()
        setupEngine(initialFrequency: initialFrequency)
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setPreferredIOBufferDuration(0.005)
            try session.setActive(true)
        } catch {
            print("AVAudioSession setup error: \(error)")
        }
    }

    private func setupEngine(initialFrequency: Double) {
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        let sr = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        self.sampleRate = sr
        let format = AVAudioFormat(standardFormatWithSampleRate: sr, channels: 1) ?? outputFormat

        let twoPi = 2.0 * Double.pi
        stateLock.withLock {
            $0.phaseIncrement = twoPi * initialFrequency / sr
        }

        let rampStep = Float(1.0 / (sr * 0.004)) // 4 ms anti-click ramp
        let maxVolume: Float = 0.92
        let lock = self.stateLock

        let node = AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            lock.withLock { state in
                for frame in 0..<Int(frameCount) {
                    if state.currentGain < state.targetGain {
                        state.currentGain = min(state.targetGain, state.currentGain + rampStep)
                    } else if state.currentGain > state.targetGain {
                        state.currentGain = max(state.targetGain, state.currentGain - rampStep)
                    }

                    let sample = state.currentGain > 0.0001
                        ? Float(sin(state.phase)) * state.currentGain * maxVolume
                        : 0.0

                    state.phase += state.phaseIncrement
                    if state.phase >= twoPi {
                        state.phase -= twoPi
                    }

                    for buffer in ablPointer {
                        let ptr = buffer.mData?.assumingMemoryBound(to: Float.self)
                        ptr?[frame] = sample
                    }
                }
            }
            return noErr
        }

        self.sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        engine.prepare()
    }

    func setFrequency(_ hz: Double) {
        let clamped = max(300.0, min(1200.0, hz))
        let inc = 2.0 * Double.pi * clamped / sampleRate
        stateLock.withLock { $0.phaseIncrement = inc }
    }

    private func ensureRunning() {
        if !engine.isRunning {
            configureAudioSession()
            do {
                try engine.start()
            } catch {
                print("AVAudioEngine start error: \(error)")
            }
        }
    }

    func toneOn() {
        ensureRunning()
        stateLock.withLock { $0.targetGain = 1.0 }
    }

    func toneOff() {
        stateLock.withLock { $0.targetGain = 0.0 }
    }
}
