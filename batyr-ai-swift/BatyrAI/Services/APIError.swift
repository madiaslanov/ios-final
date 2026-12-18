import Foundation

struct APIExchange: Sendable {
    let status: Int
    let data: Data
    var provider: String = ""
}

enum APIError: LocalizedError {
    case server(String)
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .server(let message):
            message
        case .invalidResponse:
            "Invalid response"
        }
    }
}
