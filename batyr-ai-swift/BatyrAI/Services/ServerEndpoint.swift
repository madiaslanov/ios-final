import Foundation

enum ServerEndpoint {
    static func baseURL() throws -> URL {
        #if targetEnvironment(simulator)
        guard let url = URL(string: "http://127.0.0.1:8080") else { throw APIError.invalidResponse }
        return url
        #else
        guard let url = configuredURL() else { throw APIError.invalidResponse }
        return url
        #endif
    }

    static func reachable(_ url: URL) -> URL {
        guard let host = url.host, host == "127.0.0.1" || host == "localhost" else { return url }
        guard let base = try? baseURL(),
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        parts.scheme = base.scheme
        parts.host = base.host
        parts.port = base.port
        return parts.url ?? url
    }

    private static func configuredURL() -> URL? {
        guard let file = Bundle.main.url(forResource: "ServerConfig", withExtension: "json"),
              let data = try? Data(contentsOf: file),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: String],
              let raw = object["apiBaseURL"],
              let url = URL(string: raw),
              url.host != nil else { return nil }
        return url
    }
}
