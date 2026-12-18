import Foundation

enum CharacterTheme: String, CaseIterable, Identifiable {
    case kz
    case ru
    case en

    var id: String { rawValue }

    func title(language: AppLanguage) -> String {
        switch self {
        case .kz: Strings.t("themeBatyr", language: language)
        case .ru: Strings.t("themeBogatyr", language: language)
        case .en: Strings.t("themeKnight", language: language)
        }
    }

    /// Shifts artwork whose opaque pixels sit left of the image center, so the figure stands on the screen midline.
    var horizontalNudge: CGFloat {
        switch self {
        case .kz: 0.095
        case .ru, .en: 0
        }
    }

    var voice: AppLanguage {
        switch self {
        case .kz: .kz
        case .ru: .ru
        case .en: .en
        }
    }

    var batyrImage: String { "\(rawValue)-batyr" }
    var backgroundImage: String { "\(rawValue)-background" }
    var mapDataFile: String { "\(rawValue)-mapdata" }
    var mapEngineFile: String { "\(rawValue)-countrymap" }
}
