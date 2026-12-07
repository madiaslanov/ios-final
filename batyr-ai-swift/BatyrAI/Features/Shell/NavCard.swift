import SwiftUI

struct NavCard: View {
    let title: String
    let imageName: String
    let isActive: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                isActive ? BatyrPalette.goldDark : BatyrPalette.gold
                VStack(spacing: 2) {
                    Image(imageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: isActive ? 64 : 60, height: isActive ? 68 : 64)
                        .offset(y: isActive ? -8 : 0)
                    if isActive {
                        Text(title)
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.8), radius: 1, y: 1)
                    }
                }
                .padding(.bottom, 4)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isActive ? .isSelected : [])
    }
}
