import AVFoundation

enum SplashPianoSound {
    /// Aufsteigende hohe Piano-Töne: C5 → E5 → C6 (helle Dur-Auflösung).
    private static let frequencies: [Double] = [523.25, 659.25, 1046.50]
    private static let durations: [Double] = [0.72, 0.92, 1.45]
    private static let decayRates: [Double] = [7.5, 5.8, 3.8]
    private static let amplitudes: [Double] = [0.24, 0.26, 0.27]
    private static let player = SplashTonePlayer()

    static func prepare() {
        guard runsOnDevice else { return }
        player.prepare()
    }

    /// The simulator audio server aborts the process if the splash engine starts.
    private static var runsOnDevice: Bool {
        #if targetEnvironment(simulator)
        false
        #else
        true
        #endif
    }

    static func playHit(step: Int) {
        guard runsOnDevice else { return }
        let index = min(max(step - 1, 0), frequencies.count - 1)
        player.play(
            frequency: frequencies[index],
            duration: durations[index],
            decayRate: decayRates[index],
            amplitude: amplitudes[index],
            voiceIndex: index,
            majorResolution: index == frequencies.count - 1
        )
    }
}

private final class SplashTonePlayer {
    private let engine = AVAudioEngine()
    private let playerNodes: [AVAudioPlayerNode] = (0..<3).map { _ in AVAudioPlayerNode() }
    private let sampleRate = 44_100.0
    private var isPrepared = false

    func prepare() {
        guard !isPrepared else { return }
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        for node in playerNodes {
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: format)
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            try engine.start()
            isPrepared = true
        } catch {
            isPrepared = false
        }
    }

    func play(
        frequency: Double,
        duration: Double,
        decayRate: Double,
        amplitude: Double,
        voiceIndex: Int,
        majorResolution: Bool = false
    ) {
        if !isPrepared { prepare() }
        guard isPrepared else { return }

        let node = playerNodes[min(max(voiceIndex, 0), playerNodes.count - 1)]
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }

        buffer.frameLength = frameCount
        guard let channel = buffer.floatChannelData?[0] else { return }

        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / sampleRate
            let attack = min(1, time / 0.006)
            let decay = exp(-time * decayRate)
            let release = time > duration * 0.72
                ? max(0, 1 - (time - duration * 0.72) / (duration * 0.28))
                : 1
            var sample = sin(2 * Double.pi * frequency * time)
            if majorResolution {
                sample += sin(2 * Double.pi * frequency * 1.2599 * time) * 0.15
                sample += sin(2 * Double.pi * frequency * 1.5 * time) * 0.075
            }
            channel[frame] = Float(sample * attack * decay * release * amplitude)
        }

        node.scheduleBuffer(buffer, at: nil, options: [])
        if !node.isPlaying {
            node.play()
        }
    }
}
