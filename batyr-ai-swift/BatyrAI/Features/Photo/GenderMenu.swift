import SwiftUI

struct GenderMenu: View {
    @Binding var gender: BatyrGender
    @Binding var isOpen: Bool
    let language: AppLanguage
    let isEnabled: Bool

    var body: some View {
        Button {
            guard isEnabled else { return }
            isOpen.toggle()
        } label: {
            HStack {
                Text(Strings.t(gender.titleKey, language: language))
                    .lineLimit(1)
                Spacer()
                Image(systemName: "chevron.down")
                    .rotationEffect(isOpen ? .degrees(180) : .degrees(0))
                    .font(.system(size: 12, weight: .bold))
            }
            .font(.system(size: 16))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(Color(red: 51 / 255, green: 51 / 255, blue: 51 / 255), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(white: 0.33), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.6)
        .overlay(alignment: .top) {
            if isOpen {
                VStack(spacing: 0) {
                    ForEach(BatyrGender.allCases) { option in
                        Button {
                            gender = option
                            isOpen = false
                        } label: {
                            Text(Strings.t(option.titleKey, language: language))
                                .font(.system(size: 16))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(Color(red: 68 / 255, green: 68 / 255, blue: 68 / 255), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(white: 0.33), lineWidth: 1))
                .offset(y: 50)
                .zIndex(99)
            }
        }
        .frame(maxWidth: 250)
        .zIndex(99)
    }
}
