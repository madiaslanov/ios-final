import SwiftUI

struct MapHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(BatyrPalette.titleGold)
            Text(subtitle)
                .font(.system(size: 14))
                .foregroundStyle(Color(white: 0.94))
                .multilineTextAlignment(.center)
        }
        .shadow(color: .black.opacity(0.9), radius: 2, y: 2)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.top, 12 + ScreenChrome.top)
        .padding(.bottom, 8)
        .background {
            Image("map-sky")
                .resizable()
                .scaledToFill()
                .overlay(Color.black.opacity(0.45))
        }
        .clipped()
    }
}
