import SwiftUI

struct SplashView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        GeometryReader { proxy in
            let side = min(280, proxy.size.width - 88)
            ZStack {
                BatyrPalette.modalBrown
                    .ignoresSafeArea()

                VStack(spacing: 28) {
                    Image("splash-logo")
                        .resizable()
                        .scaledToFill()
                        .frame(width: side, height: side)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .accessibilityHidden(true)

                    VStack(spacing: 8) {
                        Text("BatyrAI")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(BatyrPalette.titleGold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(Strings.t("loading", language: settings.language))
                            .font(.subheadline)
                            .foregroundStyle(BatyrPalette.cream.opacity(0.86))
                    }

                    ProgressView()
                        .controlSize(.regular)
                        .tint(BatyrPalette.titleGold)
                        .accessibilityHidden(true)
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
            }
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .combine)
    }
}
