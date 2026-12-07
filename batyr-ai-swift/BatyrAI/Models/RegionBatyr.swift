import Foundation

struct RegionBatyr: Decodable, Identifiable, Equatable {
    let id: UUID
    let name: String
    let years: String
    let description: String
    let image: String?

    enum CodingKeys: String, CodingKey {
        case name
        case years
        case description
        case image
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        name = try container.decode(String.self, forKey: .name)
        years = try container.decodeIfPresent(String.self, forKey: .years) ?? ""
        description = try container.decodeIfPresent(String.self, forKey: .description) ?? ""
        image = try container.decodeIfPresent(String.self, forKey: .image)
    }
}
