import SwiftUI

struct BatyrHomeView: View {
    @Bindable var model: BatyrHomeModel
    @Environment(AppSettings.self) private var settings
    @State private var themeOpen = false
    @State private var languageOpen = false

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .top) {
                Image(settings.theme.backgroundImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()

                VStack(spacing: 0) {
                    topBar
                        .padding(.top, ScreenChrome.top)
                    character
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.horizontal, 8)
                        .padding(.bottom, 12)
                }
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .ignoresSafeArea(edges: .top)
        .alert(model.alertMessage, isPresented: $model.isAlertPresented) {
            Button("OK", role: .cancel) {}
        }
    }

    private var topBar: some View {
        HStack(alignment: .top, spacing: 8) {
            ThemeMenu(isOpen: $themeOpen)
            Spacer(minLength: 8)
            LanguageMenu(isOpen: $languageOpen)
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .zIndex(99)
    }

    private var character: some View {
        GeometryReader { proxy in
            let fitted = fittedCharacterSize(in: proxy.size)
            Image(settings.theme.batyrImage)
                .resizable()
                .scaledToFit()
                .frame(width: fitted.width, height: fitted.height)
                .shadow(color: .black.opacity(0.28), radius: 18, y: 10)
                .offset(x: fitted.width * settings.theme.horizontalNudge)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .accessibilityHidden(true)
    }

    private func fittedCharacterSize(in size: CGSize) -> CGSize {
        let aspect = 1024.0 / 1536.0
        let widthFromHeight = size.height * aspect
        if widthFromHeight <= size.width {
            return CGSize(width: widthFromHeight, height: size.height)
        }
        return CGSize(width: size.width, height: size.width / aspect)
    }
}
