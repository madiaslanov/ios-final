import Foundation

struct PhotoSendRequest: Encodable {
    let imageURL: String

    enum CodingKeys: String, CodingKey {
        case imageURL = "imageUrl"
    }
}
