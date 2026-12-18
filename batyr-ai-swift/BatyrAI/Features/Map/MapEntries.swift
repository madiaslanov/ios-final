import Foundation

enum MapEntry {
    case message(String, error: Bool, italic: Bool)
    case title(String)
    case body(String)
    case section(String)
    case batyr(RegionBatyr)
    case event(HistoricalEvent)
}

enum MapEntries {
    static func make(region: RegionInfo?, loading: Bool, error: String?, language: AppLanguage) -> [MapEntry] {
        if loading {
            return [.message(Strings.t("mapLoading", language: language), error: false, italic: true)]
        }
        if let error {
            return [.message(error, error: true, italic: false)]
        }
        guard let region else {
            return [.message(Strings.t("mapPlaceholder", language: language), error: false, italic: false)]
        }
        var rows: [MapEntry] = [.title(region.regionName)]
        if !Strings.isLocalModeNotice(region.mainText) {
            rows.append(.body(region.mainText))
        }
        rows.append(.section(Strings.t("regionBatyrs", language: language)))
        rows.append(contentsOf: region.batyrs.map { .batyr($0) })
        rows.append(.section(Strings.t("regionEvents", language: language)))
        rows.append(contentsOf: region.historicalEvents.map { .event($0) })
        return rows
    }
}
