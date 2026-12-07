import SwiftUI

struct ProfileCard: View {
    let name: String

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .frame(width: 40, height: 40)
                .foregroundStyle(BatyrPalette.ink)
                .background(.white, in: Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 2))
                .accessibilityHidden(true)

            Text(name)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(BatyrPalette.ink)
                .lineLimit(1)

            Spacer(minLength: 8)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(
            LinearGradient(colors: [BatyrPalette.profileStart, BatyrPalette.profileEnd], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 20)
        )
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.9), lineWidth: 1))
        .shadow(color: Color(red: 65 / 255, green: 131 / 255, blue: 148 / 255).opacity(0.2), radius: 8, y: 5)
    }
}
