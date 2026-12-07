import SwiftUI

struct BottomNavBar: View {
    let height: CGFloat
    let selection: AppTab
    let language: AppLanguage
    let onSelect: (AppTab) -> Void

    var body: some View {
        HStack(spacing: 0) {
            NavCard(title: Strings.t("navPhoto", language: language), imageName: "nav-photo", isActive: selection == .photo) {
                onSelect(.photo)
            }
            divider
            NavCard(title: Strings.t("navBatyr", language: language), imageName: "nav-batyr", isActive: selection == .batyr) {
                onSelect(.batyr)
            }
            divider
            NavCard(title: Strings.t("navMap", language: language), imageName: "nav-map", isActive: selection == .map) {
                onSelect(.map)
            }
        }
        .frame(height: height)
        .background(BatyrPalette.gold)
    }

    private var divider: some View {
        Rectangle()
            .fill(BatyrPalette.goldDark.opacity(0.5))
            .frame(width: 2)
    }
}
