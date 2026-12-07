import SwiftUI

struct StatusBadge: View {
    let isRecording: Bool
    let isProcessing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        Text(isProcessing ? "🤔" : "⏹️")
            .font(.system(size: 36))
            .frame(width: 80, height: 80)
            .background(badgeColor, in: Circle())
            .scaleEffect(!reduceMotion && isRecording && pulse ? 1.12 : 1)
            .rotationEffect(!reduceMotion && isProcessing && pulse ? .degrees(360) : .degrees(0))
            .shadow(color: isRecording ? Color(red: 1, green: 77 / 255, blue: 79 / 255).opacity(0.7) : .clear, radius: pulse ? 16 : 0)
            .onAppear { pulse = true }
            .animation(animation, value: pulse)
            .accessibilityHidden(true)
    }

    private var badgeColor: Color {
        if isProcessing {
            return Color(red: 60 / 255, green: 84 / 255, blue: 153 / 255).opacity(0.7)
        }
        return Color(red: 1, green: 77 / 255, blue: 79 / 255).opacity(0.7)
    }

    private var animation: Animation? {
        guard !reduceMotion, pulse else { return nil }
        if isProcessing {
            return .linear(duration: 2).repeatForever(autoreverses: false)
        }
        return .easeInOut(duration: 1.5).repeatForever(autoreverses: true)
    }
}
