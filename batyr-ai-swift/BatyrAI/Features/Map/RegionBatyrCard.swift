import SwiftUI

struct RegionBatyrCard: View {
    let batyr: RegionBatyr

    var body: some View {
        HStack(alignment: .top, spacing: 15) {
            portrait
            VStack(alignment: .leading, spacing: 6) {
                Text("\(batyr.name) (\(batyr.years))")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Color(red: 58 / 255, green: 45 / 255, blue: 33 / 255))
                Text(batyr.description)
                    .font(.system(size: 14))
                    .foregroundStyle(Color(red: 58 / 255, green: 45 / 255, blue: 33 / 255))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(15)
        .background(BatyrPalette.cream.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(red: 221 / 255, green: 211 / 255, blue: 187 / 255), lineWidth: 1))
    }

    @ViewBuilder
    private var portrait: some View {
        if let image = batyr.image, let url = URL(string: image) {
            AsyncImage(url: url) { phase in
                if case .success(let loaded) = phase {
                    loaded.resizable().scaledToFill()
                } else {
                    placeholder
                }
            }
            .frame(width: 80, height: 80)
            .clipShape(Circle())
            .overlay(Circle().stroke(Color(red: 200 / 255, green: 188 / 255, blue: 168 / 255), lineWidth: 2))
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Image(systemName: "person.fill")
            .font(.system(size: 28))
            .foregroundStyle(Color(red: 58 / 255, green: 45 / 255, blue: 33 / 255))
            .frame(width: 80, height: 80)
            .background(BatyrPalette.cream, in: Circle())
            .overlay(Circle().stroke(Color(red: 200 / 255, green: 188 / 255, blue: 168 / 255), lineWidth: 2))
    }
}
