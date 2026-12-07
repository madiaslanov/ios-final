import SwiftUI

struct MapScreen: View {
    @Bindable var model: MapModel
    @Environment(AppSettings.self) private var settings
    @State private var fittedMapHeight: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            let mapHeight = fittedMapHeight > 40 ? fittedMapHeight : proxy.size.width * 0.62
            VStack(spacing: 0) {
                MapHeader(
                    title: Strings.t("mapTitle", language: settings.language),
                    subtitle: Strings.t("mapSubtitle", language: settings.language)
                )
                MapCanvas(theme: settings.theme, language: settings.language) { regionID in
                    model.select(regionID, language: settings.language, theme: settings.theme)
                } onHeight: { next in
                    let rounded = next.rounded()
                    let limit = proxy.size.width + 2
                    guard rounded > 40, rounded <= limit, abs(fittedMapHeight - rounded) > 2 else { return }
                    fittedMapHeight = rounded
                }
                .frame(maxWidth: .infinity)
                .frame(height: mapHeight)
                .clipped()
                infoPanel
                    .padding(.top, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
            .background(BatyrPalette.cream)
        }
        .ignoresSafeArea(edges: .top)
        .onChange(of: settings.theme) { _, _ in
            fittedMapHeight = 0
            model.resetForThemeChange()
        }
        .onChange(of: settings.language) { _, _ in
            model.reloadSelected(language: settings.language, theme: settings.theme)
        }
    }

    private var infoPanel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if model.isLoading {
                    Text(Strings.t("mapLoading", language: settings.language))
                        .frame(maxWidth: .infinity)
                        .italic()
                } else if let errorMessage = model.errorMessage {
                    Text(errorMessage)
                        .fontWeight(.bold)
                        .foregroundStyle(Color(red: 1, green: 154 / 255, blue: 154 / 255))
                        .frame(maxWidth: .infinity)
                        .multilineTextAlignment(.center)
                } else if let region = model.region {
                    regionContent(region)
                } else {
                    Text(Strings.t("mapPlaceholder", language: settings.language))
                        .frame(maxWidth: .infinity, minHeight: 88, alignment: .center)
                        .multilineTextAlignment(.center)
                }
            }
            .foregroundStyle(Color(white: 0.94))
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .background {
            Image("map-back")
                .resizable()
                .scaledToFill()
                .overlay(Color(red: 58 / 255, green: 45 / 255, blue: 33 / 255).opacity(0.82))
        }
    }

    private func regionContent(_ region: RegionInfo) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(region.regionName)
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(BatyrPalette.titleGold)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
            if !Strings.isLocalModeNotice(region.mainText) {
                Text(region.mainText)
                    .font(.system(size: 16))
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(Strings.t("regionBatyrs", language: settings.language))
                .font(.system(size: 18, weight: .semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 4)
                .overlay(alignment: .bottom) { Rectangle().fill(Color(red: 200 / 255, green: 188 / 255, blue: 168 / 255)).frame(height: 1) }
            ForEach(region.batyrs) { batyr in
                RegionBatyrCard(batyr: batyr)
            }
            Text(Strings.t("regionEvents", language: settings.language))
                .font(.system(size: 18, weight: .semibold))
                .padding(.top, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 4)
                .overlay(alignment: .bottom) { Rectangle().fill(Color(red: 200 / 255, green: 188 / 255, blue: 168 / 255)).frame(height: 1) }
            ForEach(region.historicalEvents) { event in
                EventCard(event: event)
            }
        }
    }

}

