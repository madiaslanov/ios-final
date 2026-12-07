import Foundation

struct InvoiceRequest: Encodable {
    let packageID: String

    enum CodingKeys: String, CodingKey {
        case packageID = "package_id"
    }
}
