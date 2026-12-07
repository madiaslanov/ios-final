import SwiftUI

struct WelcomeHint: View {
    let line1: String
    let line2: String
    let example: String

    var body: some View {
        VStack(spacing: 2) {
            Text(line1)
            Text(line2)
            Text(example)
                .fontWeight(.bold)
                .foregroundStyle(BatyrPalette.hintBlue)
        }
        .font(.system(size: 15))
        .foregroundStyle(Color(red: 44 / 255, green: 44 / 255, blue: 44 / 255))
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.white.opacity(0.95), in: RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
        .padding(.horizontal, 24)
        .accessibilityElement(children: .combine)
    }
}
