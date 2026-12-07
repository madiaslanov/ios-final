import Foundation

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
