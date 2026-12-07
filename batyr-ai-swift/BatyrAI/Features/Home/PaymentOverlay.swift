import SwiftUI

struct PaymentOverlay: View {
    let title: String
    let subtitle: String
    let packages: [CreditPackage]
    let language: AppLanguage
    let isLoading: Bool
    let onClose: () -> Void
    let onPurchase: (String) -> Void

    var body: some View {
        ZStack {
            Color(red: 50 / 255, green: 45 / 255, blue: 40 / 255).opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(BatyrPalette.gold)
                Text(subtitle)
                    .font(.system(size: 16))
                    .foregroundStyle(Color(red: 195 / 255, green: 184 / 255, blue: 165 / 255))
                    .multilineTextAlignment(.center)
                VStack(spacing: 12) {
                    ForEach(packages) { package in
                        Button {
                            onPurchase(package.id)
                        } label: {
                            HStack {
                                Text(Strings.generations(package.count, language: language))
                                    .fontWeight(.semibold)
                                Spacer()
                                Text(package.price)
                                    .fontWeight(.bold)
                                    .foregroundStyle(BatyrPalette.gold)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(Color(red: 30 / 255, green: 25 / 255, blue: 20 / 255).opacity(0.7), in: RoundedRectangle(cornerRadius: 6))
                            }
                            .foregroundStyle(BatyrPalette.modalText)
                            .padding(15)
                            .frame(minHeight: 52)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(BatyrPalette.gold.opacity(0.4), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                        .disabled(isLoading)
                    }
                }
                if isLoading {
                    ProgressView()
                        .tint(BatyrPalette.gold)
                }
            }
            .padding(30)
            .frame(maxWidth: 360)
            .background(
                LinearGradient(
                    colors: [Color(red: 70 / 255, green: 60 / 255, blue: 50 / 255).opacity(0.95), BatyrPalette.modalBrown.opacity(0.95)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(BatyrPalette.gold.opacity(0.5), lineWidth: 1))
            .padding(.horizontal, 24)
        }
    }
}
