import Foundation

enum Strings {
    private static var tables: [String: [String: String]] = [:]

    static func t(_ key: String, language: AppLanguage, count: Int? = nil) -> String {
        var value = table(for: language)[key] ?? table(for: .ru)[key] ?? key
        if let count {
            value = value.replacingOccurrences(of: "{{count}}", with: String(count))
        }
        return value
    }

    static func isLocalModeNotice(_ text: String) -> Bool {
        let value = text.lowercased()
        return value.contains("локальн")
            || value.contains("local mode")
            || value.contains("жергілікті режим")
    }

    static func generations(_ count: Int, language: AppLanguage) -> String {
        t("generations_\(pluralForm(count, language: language))", language: language, count: count)
    }

    private static func pluralForm(_ count: Int, language: AppLanguage) -> String {
        switch language {
        case .en:
            return count == 1 ? "one" : "many"
        case .kz:
            return "one"
        case .ru:
            let value = abs(count)
            let mod10 = value % 10
            let mod100 = value % 100
            if mod10 == 1 && mod100 != 11 { return "one" }
            if (2...4).contains(mod10) && !(12...14).contains(mod100) { return "few" }
            return "many"
        }
    }

    private static func table(for language: AppLanguage) -> [String: String] {
        if let cached = tables[language.rawValue] {
            return cached
        }
        let url = Bundle.main.url(forResource: language.rawValue, withExtension: "json", subdirectory: "Locales")
            ?? Bundle.main.url(forResource: language.rawValue, withExtension: "json")
        guard let url,
              let data = try? Data(contentsOf: url),
              let parsed = try? JSONDecoder().decode([String: String].self, from: data) else {
            return [:]
        }
        tables[language.rawValue] = parsed
        return parsed
    }
}
