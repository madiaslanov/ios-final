import SwiftUI

struct LanguageMenu: View {
    @Binding var isOpen: Bool
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button {
            isOpen.toggle()
        } label: {
            HStack(spacing: 8) {
                Image("flag-\(settings.language.rawValue)")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 24, height: 24)
                    .clipShape(Circle())
                Text(isOpen ? "▲" : "▼")
                    .font(.system(size: 10, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(width: 72, height: 44)
            .background(Color.black.opacity(0.72), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(settings.language.shortTitle)
        .fixedSize(horizontal: true, vertical: true)
        .overlay(alignment: .topTrailing) {
            if isOpen {
                VStack(spacing: 0) {
                    ForEach(AppLanguage.allCases) { language in
                        Button {
                            settings.language = language
                            isOpen = false
                        } label: {
                            HStack(spacing: 10) {
                                Image("flag-\(language.rawValue)")
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 24, height: 24)
                                    .clipShape(Circle())
                                Text(language.shortTitle)
                                    .font(.system(size: 14, weight: settings.language == language ? .bold : .regular))
                                    .foregroundStyle(.white)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 14)
                            .frame(width: 120, height: 44)
                            .background(settings.language == language ? Color(red: 0, green: 122 / 255, blue: 1) : Color.clear)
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
