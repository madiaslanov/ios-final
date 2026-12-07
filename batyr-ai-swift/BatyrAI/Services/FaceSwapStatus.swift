import Foundation

struct FaceSwapStatus: Decodable {
    let status: String
    let message: String?
    let resultURL: URL?
    let error: String?

    enum CodingKeys: String, CodingKey {
        case status
        case message
        case resultURL = "result_url"
        case error
    }
}
