import Foundation
import Observation

@MainActor
@Observable
final class BatyrHomeModel {
    var credits: Int?
    var isRecording = false
    var isProcessing = false
    var history: [ChatTurn] = []
    var replyText = ""
    var isPaymentOpen = false
    var isPaymentLoading = false
    var alertMessage = ""
    var isAlertPresented = false

    let packages = [
        CreditPackage(id: "5_gen", count: 5, price: "500 тг"),
        CreditPackage(id: "10_gen", count: 10, price: "800 тг")
    ]

    private let recorder = VoiceRecorder()
    private var awaitingPayment = false
    private var creditsBeforePayment: Int?

    init() {
        recorder.onAutoStop = { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                await self.finishRecording(language: self.activeLanguage, initData: self.activeInitData)
            }
        }
    }

    private var activeLanguage: AppLanguage = .ru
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
            present(Strings.t("micDenied", language: activeLanguage))
            return
        }
        do {
            try recorder.start()
            isRecording = true
        } catch {
            present(error.localizedDescription)
        }
    }

    private func finishRecording(language: AppLanguage, initData: String) async {
        guard isRecording else { return }
        isRecording = false
        guard let url = recorder.stop(),
              let data = try? Data(contentsOf: url),
              data.count > 500 else { return }
        isProcessing = true
        defer { isProcessing = false }
        do {
            let reply = try await APIClient(initData: initData, languageCode: language.rawValue).ask(audio: data, history: history)
            let answer = reply.assistantText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !answer.isEmpty, !Strings.isLocalModeNotice(answer) else { return }
            if !reply.userText.isEmpty {
                history.append(ChatTurn(role: "user", content: reply.userText))
            }
            history.append(ChatTurn(role: "assistant", content: answer))
            replyText = answer
        } catch {
            present(error.localizedDescription)
        }
    }

    private func present(_ message: String) {
        alertMessage = message
        isAlertPresented = true
    }
}
