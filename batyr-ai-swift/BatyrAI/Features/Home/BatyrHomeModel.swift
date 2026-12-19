import Foundation
import Observation

@MainActor
@Observable
final class BatyrHomeModel {
    var credits: Int?
    var isRecording = false
    var isProcessing = false
    var isSpeaking = false
    var notice = ""
    var history: [ChatTurn] = []
    var replyText = ""
    var sessionLog = ""
    var isPaymentOpen = false
    var isPaymentLoading = false
    var alertMessage = ""
    var isAlertPresented = false

    let packages = [
        CreditPackage(id: "5_gen", count: 5, price: "500 тг"),
        CreditPackage(id: "10_gen", count: 10, price: "800 тг")
    ]

    private let recorder = VoiceRecorder()
    private let player = SpeechPlayer()
    private let transcriber = SpeechTranscriber()
    private let deviceSpeaker = DeviceSpeaker()
    private var speakToken = 0
    private var awaitingPayment = false
    private var creditsBeforePayment: Int?

    init() {
        recorder.onAutoStop = { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                await self.finishRecording(language: self.activeLanguage, initData: self.activeInitData)
            }
        }
        player.onFinish = { [weak self] in
            self?.isSpeaking = false
        }
    }

    private var activeLanguage: AppLanguage = .ru
    private var activeTheme: CharacterTheme = .kz
    private var activeInitData = ""

    func refreshCredits(language: AppLanguage, initData: String) async {
        guard !initData.isEmpty else { return }
        do {
            let value = try await APIClient(initData: initData, languageCode: language.rawValue).credits()
            let previous = credits
            credits = value
            if awaitingPayment, let baseline = creditsBeforePayment ?? previous, value > baseline {
                awaitingPayment = false
                isPaymentOpen = false
                present("Success!\nPayment was successful! Your balance has been updated.")
            }
        } catch {
            if credits != nil {
                present("Failed to load your balance.")
            }
        }
    }

    func ask(theme: CharacterTheme, interface: AppLanguage, initData: String) async {
        activeTheme = theme
        activeLanguage = interface
        activeInitData = initData
        if isSpeaking {
            stopSpeaking()
            return
        }
        if isProcessing { return }
        if isRecording {
            await finishRecording(language: interface, initData: initData)
        } else {
            note("Слушаю вопрос…")
            await startRecording()
        }
    }

    func stopSpeaking() {
        speakToken += 1
        player.stop()
        deviceSpeaker.stop()
        isSpeaking = false
    }

    func speak(theme: CharacterTheme, interface: AppLanguage, initData: String) async {
        if player.isPlaying {
            player.stop()
            speakToken += 1
            return
        }
        speakToken += 1
        let token = speakToken
        let voice = theme.voice
        do {
            let data = try await APIClient(initData: initData, languageCode: voice.rawValue)
                .speech(text: Strings.t("batyrSpeech", language: voice))
            guard token == speakToken else { return }
            try player.play(data: data)
        } catch {
            guard token == speakToken else { return }
            present(Strings.t("ttsError", language: interface))
        }
    }

    func toggleRecording(language: AppLanguage, initData: String) async {
        activeLanguage = language
        activeInitData = initData
        if isRecording {
            await finishRecording(language: language, initData: initData)
        } else if !isProcessing {
            await startRecording()
        }
    }

    func purchase(packageID: String, language: AppLanguage, initData: String, open: (URL) -> Void) async {
        isPaymentLoading = true
        defer { isPaymentLoading = false }
        do {
            let url = try await APIClient(initData: initData, languageCode: language.rawValue).invoice(packageID: packageID)
            creditsBeforePayment = credits
            awaitingPayment = true
            open(url)
        } catch {
            present("Error: \(error.localizedDescription)")
        }
    }

    private func startRecording() async {
        let allowed = await recorder.requestPermission()
        guard allowed else {
            note("Микрофон: доступ запрещён")
            present(Strings.t("micDenied", language: activeLanguage))
            return
        }
        do {
            try recorder.start()
            isRecording = true
            notice = ""
            replyText = ""
            note("Запись началась")
        } catch {
            note("Запись: \(error.localizedDescription)")
            present(error.localizedDescription)
        }
    }

    private func finishRecording(language: AppLanguage, initData: String) async {
        guard isRecording else { return }
        isRecording = false
        guard let url = recorder.stop(), let data = try? Data(contentsOf: url) else {
            note("Запись: файл не прочитан")
            return
        }
        note("Запись: \(data.count) байт")
        guard data.count > 500 else {
            note("Запись слишком короткая, вопрос не отправлен")
            notice = "short"
            return
        }
        isProcessing = true
        defer { isProcessing = false }
        let voice = activeTheme.voice
        let heard = await heardQuestion(url: url, voice: voice)
        let client = APIClient(initData: initData, languageCode: voice.rawValue)
        var answer = ""
        if !heard.isEmpty {
            answer = await deepSeekAnswer(heard, voice: voice, client: client)
        }
        if answer.isEmpty {
            guard !heard.isEmpty else {
                note("Ответ: пусто")
                note("Озвучка: не вызвана")
                notice = "unheard"
                return
            }
            answer = Self.localAnswer(question: heard, voice: voice)
            note("Ответ собран на устройстве: DeepSeek не ответил")
        }
        note("Ответ: \(answer)")
        if !heard.isEmpty {
            history.append(ChatTurn(role: "user", content: heard))
        }
        history.append(ChatTurn(role: "assistant", content: answer))
        replyText = answer
        await speakAnswer(answer, voice: voice, client: client)
    }

    private func deepSeekAnswer(_ question: String, voice: AppLanguage, client: APIClient) async -> String {
        do {
            let exchange = try await client.answerExchange(text: question, history: history)
            note("DeepSeek: HTTP \(exchange.status) \(Self.excerpt(exchange.data))")
            guard (200..<300).contains(exchange.status),
                  let object = try? JSONSerialization.jsonObject(with: exchange.data) as? [String: Any],
                  let text = object["assistantText"] as? String else { return "" }
            return text.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            note("DeepSeek: \(error.localizedDescription)")
            return ""
        }
    }

    private func heardQuestion(url: URL, voice: AppLanguage) async -> String {
        note("Распознаю вопрос на устройстве…")
        switch await transcriber.transcribe(url: url, language: voice) {
        case .success(let heard):
            if heard.locale != voice.speechCode {
                note("Распознавание \(voice.speechCode) недоступно, использован \(heard.locale)")
            }
            note("Вопрос: \(heard.text)")
            return heard.text
        case .failure(let error):
            note("Вопрос: \(error.localizedDescription)")
            return ""
        }
    }

    private static func localAnswer(question: String, voice: AppLanguage) -> String {
        switch voice {
        case .ru: "Я богатырь. Ты спросил: \(question)"
        case .en: "I am a knight. You asked: \(question)"
        case .kz: "Мен батырмын. Сенің сұрағың: \(question)"
        }
    }

    private func speakAnswer(_ text: String, voice: AppLanguage, client: APIClient) async {
        speakToken += 1
        let token = speakToken
        do {
            let exchange = try await client.speechExchange(text: text)
            guard token == speakToken else { return }
            guard (200..<300).contains(exchange.status) else {
                note("Озвучка: HTTP \(exchange.status) \(Self.engine(exchange))\(Self.excerpt(exchange.data))")
                await speakOnDevice(text, voice: voice, token: token)
                return
            }
            note("Озвучка: HTTP \(exchange.status) \(Self.engine(exchange))\(exchange.data.count) байт")
            if Self.excerpt(exchange.data).isEmpty, exchange.data.count > 1000 {
                try player.play(data: exchange.data)
                isSpeaking = true
                note("Озвучка: воспроизведение с сервера")
                return
            }
            note("Озвучка сервера без звука, говорю на устройстве")
            await speakOnDevice(text, voice: voice, token: token)
        } catch {
            guard token == speakToken else { return }
            note("Озвучка: \(error.localizedDescription)")
            await speakOnDevice(text, voice: voice, token: token)
        }
    }

    private func speakOnDevice(_ text: String, voice: AppLanguage, token: Int) async {
        isSpeaking = true
        let spoken = await deviceSpeaker.speak(text, language: voice)
        guard token == speakToken else { return }
        isSpeaking = false
        note("Озвучка: устройство \(spoken), завершена")
    }

    private func note(_ line: String) {
        sessionLog = sessionLog.isEmpty ? line : sessionLog + "\n" + line
        print("[Batyr] \(line)")
    }

    private static func engine(_ exchange: APIExchange) -> String {
        exchange.provider.isEmpty ? "" : "\(exchange.provider), "
    }

    private static func excerpt(_ data: Data) -> String {
        let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard text.hasPrefix("{") || text.hasPrefix("[") else { return "" }
        return String(text.prefix(180))
    }

    private func present(_ message: String) {
        alertMessage = message
        isAlertPresented = true
    }
}
