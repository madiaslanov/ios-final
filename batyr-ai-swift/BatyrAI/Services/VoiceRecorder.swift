import AVFoundation
import Foundation

final class VoiceRecorder: @unchecked Sendable {
    private let engine = AVAudioEngine()
    private var audioFile: AVAudioFile?
    private let stateLock = NSLock()
    private var lastSound = Date()
    private var heardSpeech = false
    private var stopped = false
    private var didRequestStop = false
    private var silenceSeconds: TimeInterval = 2
    private var outputURL: URL?
    var onAutoStop: (@Sendable () -> Void)?

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }
    }

    func start(silenceSeconds: TimeInterval = 2) throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.defaultToSpeaker, .allowBluetoothHFP])
        try session.setActive(true)

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            throw APIError.server("Microphone is unavailable.")
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("recording-\(UUID().uuidString).wav")
        let file = try AVAudioFile(forWriting: url, settings: format.settings)
        stateLock.lock()
        audioFile = file
        outputURL = url
        stopped = false
        didRequestStop = false
        self.silenceSeconds = silenceSeconds
        lastSound = Date()
        heardSpeech = false
        stateLock.unlock()

        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 2048, format: format) { [weak self] buffer, _ in
            self?.consume(buffer)
        }
        engine.prepare()
        try engine.start()
    }

    func stop() -> URL? {
        stateLock.lock()
        stopped = true
        let url = outputURL
        stateLock.unlock()
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        audioFile = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return url
    }

    private func consume(_ buffer: AVAudioPCMBuffer) {
        stateLock.lock()
        let file = audioFile
        let isStopped = stopped
        stateLock.unlock()
        guard let file, !isStopped else { return }
        try? file.write(from: buffer)

        let loud = rms(buffer) > 0.015
        stateLock.lock()
        if loud {
            lastSound = Date()
            heardSpeech = true
        }
        let silentFor = Date().timeIntervalSince(lastSound)
        let shouldStop = heardSpeech && !loud && silentFor >= silenceSeconds && !didRequestStop
        if shouldStop {
            didRequestStop = true
        }
        let callback = onAutoStop
        stateLock.unlock()
        if shouldStop {
            DispatchQueue.main.async {
                callback?()
            }
        }
    }

    private func rms(_ buffer: AVAudioPCMBuffer) -> Float {
        guard let channel = buffer.floatChannelData?[0] else { return 1 }
        let count = Int(buffer.frameLength)
        guard count > 0 else { return 0 }
        var sum: Float = 0
        for index in 0..<count {
            let sample = channel[index]
            sum += sample * sample
        }
        return sqrt(sum / Float(count))
    }
}
