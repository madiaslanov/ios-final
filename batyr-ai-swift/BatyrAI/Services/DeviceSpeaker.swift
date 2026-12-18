import AVFoundation

@MainActor
final class DeviceSpeaker: NSObject, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var finish: (() -> Void)?
    private var finished = false

    func speak(_ text: String, language: AppLanguage) async -> String {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio)
        try? session.setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        let voice = AVSpeechSynthesisVoice(language: language.speechCode)
        utterance.voice = voice
        synthesizer.delegate = self
        finished = false
        await withCheckedContinuation { continuation in
            finish = { continuation.resume() }
            synthesizer.speak(utterance)
        }
        return voice?.language ?? "default"
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        complete()
    }

    private func complete() {
        guard !finished else { return }
        finished = true
        finish?()
        finish = nil
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in self.complete() }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in self.complete() }
    }
}
