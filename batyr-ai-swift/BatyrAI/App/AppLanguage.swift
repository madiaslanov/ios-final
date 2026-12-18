import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case kz
    case ru
    case en

    var id: String { rawValue }

    var shortTitle: String {
        rawValue.uppercased()
    }

    var speechCode: String {
        switch self {
        case .ru: "ru-RU"
        case .en: "en-US"
        case .kz: "kk-KZ"
        }
    }

    static func detected() -> AppLanguage {
        let code = Locale.current.language.languageCode?.identifier ?? "ru"
        if code == "kk" || code == "kz" { return .kz }
        if code == "en" { return .en }
        return .ru
    }
}
