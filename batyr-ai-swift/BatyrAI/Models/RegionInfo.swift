import Foundation

struct RegionInfo: Decodable, Equatable {
    let regionName: String
    let mainText: String
    let batyrs: [RegionBatyr]
    let historicalEvents: [HistoricalEvent]

    enum CodingKeys: String, CodingKey {
        case regionName = "region_name"
        case mainText = "main_text"
        case batyrs
        case historicalEvents = "historical_events"
    }
}
