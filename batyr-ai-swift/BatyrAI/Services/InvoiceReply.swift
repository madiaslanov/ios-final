import Foundation

struct InvoiceReply: Decodable {
    let invoiceLink: String

    enum CodingKeys: String, CodingKey {
        case invoiceLink = "invoice_link"
    }
}
