import Foundation
import Speech

final class SpeechTranscriber {
    func transcribe(url: URL, language: AppLanguage) async -> Result<(text: String, locale: String), Error> {
        do {
            try await authorize()
        } catch {
            return .failure(error)
        }
        var lastError: Error = APIError.server("Распознавание \(language.speechCode) недоступно")
        var seen: Set<String> = []
        for code in [language.speechCode, "ru-RU", "en-US"] where seen.insert(code).inserted {
            guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: code)), recognizer.isAvailable else {
                continue
            }
            do {
                let text = try await recognize(url: url, recognizer: recognizer)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !text.isEmpty {
                    return .success((text, code))
                }
            } catch {
                lastError = error
            }
        }
        return .failure(lastError)
    }

    private func authorize() async throws {
        let status = SFSpeechRecognizer.authorizationStatus()
        if status == .authorized { return }
        if status != .notDetermined { throw APIError.server("Распознавание речи запрещено") }
        let granted = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
        if !granted { throw APIError.server("Распознавание речи запрещено") }
    }

    private func recognize(url: URL, recognizer: SFSpeechRecognizer) async throws -> String {
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false
        let gate = ResumeOnce()
        return try await withCheckedThrowingContinuation { continuation in
            recognizer.recognitionTask(with: request) { result, error in
                if let result, result.isFinal {
                    gate.finish { continuation.resume(returning: result.bestTranscription.formattedString) }
                } else if let error {
                    gate.finish { continuation.resume(throwing: error) }
                }
            }
        }
    }
}

private final class ResumeOnce: @unchecked Sendable {
    private let lock = NSLock()
    private var done = false

    func finish(_ body: () -> Void) {
        lock.lock()
        defer { lock.unlock() }
        guard !done else { return }
        done = true
        body()
    }
}
