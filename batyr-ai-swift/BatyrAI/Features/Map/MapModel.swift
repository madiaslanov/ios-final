import Foundation
import Observation

@MainActor
@Observable
final class MapModel {
    var selectedRegionID: String?
    var region: RegionInfo?
    var isLoading = false
    var errorMessage: String?
    var lastClosedItem: RegionDetailItem?

    private var loadTask: Task<Void, Never>?

    func select(_ regionID: String, language: AppLanguage, theme: CharacterTheme) {
        guard let regionID = Self.regionCode(in: regionID) else { return }
        selectedRegionID = regionID
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            await self?.load(regionID: regionID, language: language, theme: theme)
        }
    }

    func reloadSelected(language: AppLanguage, theme: CharacterTheme) {
        guard let selectedRegionID else { return }
        select(selectedRegionID, language: language, theme: theme)
    }

    func resetForThemeChange() {
        loadTask?.cancel()
        selectedRegionID = nil
        region = nil
        errorMessage = nil
        isLoading = false
    }

    static func regionCode(in raw: String) -> String? {
        let pattern = #"[Kk][Zz]\d{2}|[Gg][Bb][A-Za-z0-9]{2,5}|[Rr][Uu][A-Za-z0-9]{2,5}"#
        if let range = raw.range(of: pattern, options: .regularExpression) {
            return String(raw[range]).uppercased()
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.range(of: #"^[A-Za-z0-9]{3,10}$"#, options: .regularExpression) != nil else { return nil }
        return trimmed.uppercased()
    }

    private func load(regionID: String, language: AppLanguage, theme: CharacterTheme) async {
        region = nil
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            let info = try await APIClient(initData: "", languageCode: language.rawValue).region(id: regionID, theme: theme)
            if Task.isCancelled || selectedRegionID != regionID { return }
            region = info
        } catch {
            if Task.isCancelled { return }
            errorMessage = error.localizedDescription
        }
    }
}

extension MapModel: RegionDetailViewControllerDelegate {
    func regionDetailViewController(_ controller: RegionDetailViewController, didClose item: RegionDetailItem) {
        lastClosedItem = item
    }
}
