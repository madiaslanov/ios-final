import SwiftUI

struct EventCard: View {
    let event: HistoricalEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(event.name) (\(event.period))")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color(red: 58 / 255, green: 45 / 255, blue: 33 / 255))
            Text(event.description)
                .font(.system(size: 14))
                .foregroundStyle(Color(red: 58 / 255, green: 45 / 255, blue: 33 / 255))
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(BatyrPalette.cream.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 221 / 255, green: 211 / 255, blue: 187 / 255), lineWidth: 1))
    }
}
