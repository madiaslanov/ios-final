import SwiftUI

struct ThemeMenu: View {
    @Binding var isOpen: Bool
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button {
            isOpen.toggle()
        } label: {
            HStack(spacing: 8) {
                Text(settings.theme.title(language: settings.language))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(isOpen ? "▲" : "▼")
                    .font(.system(size: 10, weight: .bold))
            }
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(width: 168, height: 44)
            .background(Color.black.opacity(0.72), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(settings.theme.title(language: settings.language))
        .fixedSize(horizontal: true, vertical: true)
        .overlay(alignment: .topLeading) {
            if isOpen {
                VStack(spacing: 0) {
                    ForEach(CharacterTheme.allCases) { theme in
                        Button {
                            settings.theme = theme
                            isOpen = false
                        } label: {
                            Text(theme.title(language: settings.language))
                                .font(.system(size: 14, weight: settings.theme == theme ? .bold : .regular))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 16)
                                .frame(minWidth: 168, minHeight: 44)
                                .background(settings.theme == theme ? Color(red: 0, green: 122 / 255, blue: 1) : Color.clear)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
                .background(Color(red: 30 / 255, green: 30 / 255, blue: 40 / 255), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.15), lineWidth: 1))
                .offset(y: 48)
            }
        }
        .zIndex(isOpen ? 99 : 0)
    }
}
