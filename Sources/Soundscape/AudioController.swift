import AVFoundation
import Foundation

@MainActor
final class AudioController {
    private let engine = AVAudioEngine()
    private let noisePlayer = AVAudioPlayerNode()
    private let generator: SoundGenerator
    private var recordingPlayer: AVAudioPlayer?
    private(set) var state: PlaybackState = .stopped
    private(set) var sound: Sound
    var onStateChange: ((PlaybackState) -> Void)?

    init(sound: Sound, generator: SoundGenerator = SoundGenerator()) {
        self.sound = sound
        self.generator = generator
        engine.attach(noisePlayer)
        observeEngineChanges()
    }

    func play() throws {
        switch state {
        case .playing:
            return
        case .paused:
            try resume()
        case .stopped:
            try prepareAndStart()
        }
        setState(.playing)
    }

    func pause() {
        guard state == .playing else { return }
        if let recordingPlayer {
            recordingPlayer.pause()
        } else {
            noisePlayer.pause()
            engine.pause()
        }
        setState(.paused)
    }

    func stop() {
        recordingPlayer?.stop()
        recordingPlayer = nil
        noisePlayer.stop()
        engine.stop()
        engine.reset()
        setState(.stopped)
    }

    func select(_ newSound: Sound) throws {
        guard newSound != sound else { return }
        let shouldResume = state == .playing
        stop()
        sound = newSound
        if shouldResume { try play() }
    }

    private func resume() throws {
        if let recordingPlayer {
            recordingPlayer.play()
        } else {
            try engine.start()
            noisePlayer.play()
        }
    }

    private func prepareAndStart() throws {
        if let fileName = sound.recordingName {
            try startRecording(named: fileName)
        } else {
            try startGeneratedNoise()
        }
    }

    private func startRecording(named name: String) throws {
        let player = try AVAudioPlayer(contentsOf: recordingURL(named: name))
        player.numberOfLoops = -1
        player.volume = 1
        guard player.prepareToPlay(), player.play() else {
            throw AudioError.playbackFailed(name)
        }
        recordingPlayer = player
    }

    private func startGeneratedNoise() throws {
        let format = AVAudioFormat(
            standardFormatWithSampleRate: generator.sampleRate,
            channels: 1
        )!
        let samples = generator.generate(sound, seed: UInt64.random(in: 1...UInt64.max))
        guard let buffer = AVAudioPCMBuffer(
            pcmFormat: format,
            frameCapacity: AVAudioFrameCount(samples.count)
        ) else {
            throw AudioError.bufferAllocationFailed
        }
        buffer.frameLength = buffer.frameCapacity
        samples.withUnsafeBufferPointer { source in
            buffer.floatChannelData?[0].update(from: source.baseAddress!, count: samples.count)
        }
        engine.disconnectNodeOutput(noisePlayer)
        engine.connect(noisePlayer, to: engine.mainMixerNode, format: format)
        noisePlayer.scheduleBuffer(buffer, at: nil, options: .loops)
        engine.prepare()
        try engine.start()
        noisePlayer.play()
    }

    private func recordingURL(named name: String) throws -> URL {
        guard let url = Bundle.main.url(
            forResource: name,
            withExtension: "m4a",
            subdirectory: "Audio"
        ) else {
            throw AudioError.missingRecording(name)
        }
        return url
    }

    private func observeEngineChanges() {
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.recoverNoiseAfterConfigurationChange() }
        }
    }

    private func recoverNoiseAfterConfigurationChange() {
        guard state == .playing, recordingPlayer == nil else { return }
        do {
            noisePlayer.stop()
            engine.stop()
            try startGeneratedNoise()
        } catch {
            setState(.stopped)
        }
    }

    private func setState(_ newState: PlaybackState) {
        state = newState
        onStateChange?(newState)
    }
}

enum AudioError: LocalizedError {
    case bufferAllocationFailed
    case missingRecording(String)
    case playbackFailed(String)

    var errorDescription: String? {
        switch self {
        case .bufferAllocationFailed:
            "Soundscape could not allocate its small audio buffer."
        case .missingRecording(let name):
            "The bundled \(name) recording is missing. Reinstall Soundscape."
        case .playbackFailed(let name):
            "Soundscape could not play the bundled \(name) recording."
        }
    }
}
