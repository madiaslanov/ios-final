import Foundation
import Observation

@MainActor
@Observable
final class AppSettings {
    var language: AppLanguage {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: Self.languageKey)
        }
    }

    var theme: CharacterTheme = .kz
    var telegramInitData = ""

    init() {
        if let stored = UserDefaults.standard.string(forKey: Self.languageKey),
           let language = AppLanguage(rawValue: stored) {
            self.language = language
        } else {
            language = .ru
        }
    }

    private static let languageKey = "batyr.uiLanguage"
}
