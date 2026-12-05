import AVFoundation
import os

/// Low-latency 650 Hz sine-wave generator using AVAudioEngine.
/// Uses `.playback` audio session category so tone plays even when the iPhone silent switch is on.
final class AudioToneEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let stateLock = OSAllocatedUnfairLock(initialState: ToneState())
    private var isStarted = false

    private struct ToneState {
        var targetGain: Float = 0.0
        var currentGain: Float = 0.0
        var phase: Double = 0.0
    }

    init() {
        configureAudioSession()
        setupEngine()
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

    private func setupEngine() {
        let outputFormat = engine.outputNode.outputFormat(forBus: 0)
        let sampleRate = outputFormat.sampleRate > 0 ? outputFormat.sampleRate : 44100.0
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)
            ?? outputFormat

        let frequency = 650.0
        let twoPi = 2.0 * Double.pi
        let phaseIncrement = twoPi * frequency / sampleRate
        let rampStep = Float(1.0 / (sampleRate * 0.005)) // 5 ms anti-click ramp
        let maxVolume: Float = 0.45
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

                    state.phase += phaseIncrement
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

    private func ensureRunning() {
        if !engine.isRunning {
            configureAudioSession()
            do {
                try engine.start()
                isStarted = true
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
