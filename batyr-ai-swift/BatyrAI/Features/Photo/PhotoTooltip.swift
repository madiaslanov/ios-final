import SwiftUI

struct PhotoTooltip: View {
    let text: String
    @State private var isVisible = false

    var body: some View {
        Button {
            isVisible.toggle()
        } label: {
            Text("ℹ️")
                .font(.system(size: 18))
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(text)
        .overlay(alignment: .top) {
            if isVisible {
                Text(text)
                    .font(.system(size: 14))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .padding(8)
                    .frame(width: 240)
                    .background(Color(white: 0.2), in: RoundedRectangle(cornerRadius: 6))
                    .offset(y: 48)
                    .zIndex(99)
            }
        }
        .zIndex(99)
    }
}
