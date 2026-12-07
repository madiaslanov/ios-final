import Foundation

struct HistoricalEvent: Decodable, Identifiable, Equatable {
    let id: UUID
    let name: String
    let period: String
    let description: String

    enum CodingKeys: String, CodingKey {
        case name
        case period
        case description
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        name = try container.decode(String.self, forKey: .name)
        period = try container.decodeIfPresent(String.self, forKey: .period) ?? ""
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
    }
}
