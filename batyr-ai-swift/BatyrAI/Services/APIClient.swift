import Foundation

struct APIClient: Sendable {
    var initData: String
    var languageCode: String

    // MARK: - Requests

    func credits() async throws -> Int {
        let data = try await send(path: "/api/user/status")
        let status = try JSONDecoder().decode(UserStatusReply.self, from: data)
        return status.credits
    }

    func invoice(packageID: String) async throws -> URL {
        let body = try JSONEncoder().encode(InvoiceRequest(packageID: packageID))
        let data = try await send(path: "/api/create-invoice", method: "POST", body: body, contentType: "application/json")
        let reply = try JSONDecoder().decode(InvoiceReply.self, from: data)
        guard let url = URL(string: reply.invoiceLink) else { throw APIError.invalidResponse }
        return url
    }

    func ask(audio: Data, history: [ChatTurn]) async throws -> AssistantReply {
        let historyData = try JSONEncoder().encode(history)
        let historyJSON = String(data: historyData, encoding: .utf8) ?? "[]"
        let form = multipart(
            fields: ["history_json": historyJSON],
            fileField: "audio_file",
            fileName: "recording.wav",
            mime: "audio/wav",
            fileData: audio
        )
        let data = try await send(path: "/api/ask-assistant", method: "POST", body: form.body, contentType: "multipart/form-data; boundary=\(form.boundary)")
        return try JSONDecoder().decode(AssistantReply.self, from: data)
    }

    func startFaceSwap(photo: Data, gender: BatyrGender) async throws -> String {
        let form = multipart(
            fields: ["gender": gender.rawValue],
            fileField: "user_photo",
            fileName: "portrait.jpg",
            mime: "image/jpeg",
            fileData: photo
        )
        var headers = extraUserHeaders()
        headers["Content-Type"] = "multipart/form-data; boundary=\(form.boundary)"
        let data = try await send(path: "/api/start-face-swap", method: "POST", body: form.body, extraHeaders: headers)
        return try JSONDecoder().decode(StartTaskReply.self, from: data).jobID
    }

    func taskStatus(jobID: String) async throws -> FaceSwapStatus {
        let data = try await send(path: "/api/task-status/\(jobID)")
        return try JSONDecoder().decode(FaceSwapStatus.self, from: data)
    }

    func sendPhotoToChat(imageURL: URL) async throws {
        let body = try JSONEncoder().encode(PhotoSendRequest(imageURL: imageURL.absoluteString))
        _ = try await send(path: "/api/send-photo-to-chat", method: "POST", body: body, contentType: "application/json")
    }

    func region(id: String, theme: CharacterTheme) async throws -> RegionInfo {
        let encoded = id.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? id
        let data = try await send(
            path: "/api/region/\(encoded)",
            query: [URLQueryItem(name: "theme", value: theme.rawValue)],
            authenticated: false
        )
        return try JSONDecoder().decode(RegionInfo.self, from: data)
    }

    func speech(text: String) async throws -> Data {
        let exchange = try await speechExchange(text: text)
        guard (200..<300).contains(exchange.status) else {
            throw APIError.server(Self.message(from: exchange.data) ?? HTTPURLResponse.localizedString(forStatusCode: exchange.status))
        }
        return exchange.data
    }

    func askExchange(audio: Data, history: [ChatTurn]) async throws -> APIExchange {
        let historyData = try JSONEncoder().encode(history)
        let historyJSON = String(data: historyData, encoding: .utf8) ?? "[]"
        let form = multipart(
            fields: ["history_json": historyJSON],
            fileField: "audio_file",
            fileName: "recording.wav",
            mime: "audio/wav",
            fileData: audio
        )
        return try await sendRaw(
            path: "/api/ask-assistant",
            method: "POST",
            body: form.body,
            contentType: "multipart/form-data; boundary=\(form.boundary)"
        )
    }

    func answerExchange(text: String, history: [ChatTurn]) async throws -> APIExchange {
        struct Body: Encodable {
            let text: String
            let history: [ChatTurn]
        }
        let body = try JSONEncoder().encode(Body(text: text, history: history))
        return try await sendRaw(path: "/api/answer", method: "POST", body: body, contentType: "application/json", authenticated: false)
    }

    func speechExchange(text: String) async throws -> APIExchange {
        let body = try JSONEncoder().encode(SpeechRequest(text: text))
        return try await sendRaw(path: "/api/tts", method: "POST", body: body, contentType: "application/json", authenticated: false)
    }

    // MARK: - Transport

    private func send(
        path: String,
        method: String = "GET",
        body: Data? = nil,
        contentType: String? = nil,
        query: [URLQueryItem] = [],
        extraHeaders: [String: String] = [:],
        authenticated: Bool = true
    ) async throws -> Data {
        let exchange = try await sendRaw(
            path: path,
            method: method,
            body: body,
            contentType: contentType,
            query: query,
            extraHeaders: extraHeaders,
            authenticated: authenticated
        )
        guard (200..<300).contains(exchange.status) else {
            throw APIError.server(Self.message(from: exchange.data) ?? HTTPURLResponse.localizedString(forStatusCode: exchange.status))
        }
        return exchange.data
    }

    private func sendRaw(
        path: String,
        method: String = "GET",
        body: Data? = nil,
        contentType: String? = nil,
        query: [URLQueryItem] = [],
        extraHeaders: [String: String] = [:],
        authenticated: Bool = true
    ) async throws -> APIExchange {
        var request = URLRequest(url: try url(path: path, query: query))
        request.httpMethod = method
        request.timeoutInterval = 90
        request.setValue(languageCode, forHTTPHeaderField: "Accept-Language")
        if authenticated {
            request.setValue(initData, forHTTPHeaderField: "X-Telegram-Init-Data")
        }
        if let contentType {
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        for (field, value) in extraHeaders where field != "Content-Type" || contentType == nil {
            request.setValue(value, forHTTPHeaderField: field)
        }
        if extraHeaders["Content-Type"] != nil {
            request.setValue(extraHeaders["Content-Type"], forHTTPHeaderField: "Content-Type")
        }
        request.httpBody = body

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }
        let provider = http.value(forHTTPHeaderField: "X-TTS-Provider") ?? ""
        return APIExchange(status: http.statusCode, data: data, provider: provider)
    }

    private func url(path: String, query: [URLQueryItem]) throws -> URL {
        guard var components = URLComponents(url: try localBaseURL(), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidResponse
        }
        components.path = path
        if !query.isEmpty {
            components.queryItems = query
        }
        guard let url = components.url else { throw APIError.invalidResponse }
        return url
    }

    private func localBaseURL() throws -> URL {
        var components = URLComponents()
        components.scheme = "http"
        components.host = "127.0.0.1"
        components.port = 8080
        guard let url = components.url else { throw APIError.invalidResponse }
        return url
    }

    // MARK: - Telegram

    private func extraUserHeaders() -> [String: String] {
        guard let user = telegramUser() else { return [:] }
        var headers: [String: String] = [:]
        if let id = user["id"] as? Int {
            headers["X-Telegram-User-Id"] = String(id)
        } else if let id = user["id"] as? String {
            headers["X-Telegram-User-Id"] = id
        }
        headers["X-Telegram-Username"] = base64(user["username"] as? String ?? "")
        headers["X-Telegram-First-Name"] = base64(user["first_name"] as? String ?? "")
        return headers
    }

    private func telegramUser() -> [String: Any]? {
        let parts = initData.split(separator: "&")
        for part in parts {
            let pair = part.split(separator: "=", maxSplits: 1).map(String.init)
            guard pair.count == 2, pair[0] == "user" else { continue }
            let decoded = pair[1].removingPercentEncoding ?? pair[1]
            guard let data = decoded.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
            return object
        }
        return nil
    }

    private func base64(_ value: String) -> String {
        Data(value.utf8).base64EncodedString()
    }

    // MARK: - Body

    private func multipart(fields: [String: String], fileField: String, fileName: String, mime: String, fileData: Data) -> (body: Data, boundary: String) {
        let boundary = "Boundary-\(UUID().uuidString)"
        var body = Data()
        for (key, value) in fields {
            body.append(text: "--\(boundary)\r\n")
            body.append(text: "Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n")
            body.append(text: "\(value)\r\n")
        }
        body.append(text: "--\(boundary)\r\n")
        body.append(text: "Content-Disposition: form-data; name=\"\(fileField)\"; filename=\"\(fileName)\"\r\n")
        body.append(text: "Content-Type: \(mime)\r\n\r\n")
        body.append(fileData)
        body.append(text: "\r\n--\(boundary)--\r\n")
        return (body, boundary)
    }

    private static func message(from data: Data) -> String? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return String(data: data, encoding: .utf8)
        }
        if let detail = object["detail"] as? String { return detail }
        if let detail = object["detail"] { return String(describing: detail) }
        if let error = object["error"] as? String { return error }
        if let description = object["description"] as? String { return description }
        if let text = String(data: data, encoding: .utf8), !text.isEmpty {
            return String(text.prefix(180))
        }
        return nil
    }
}

private extension Data {
    mutating func append(text: String) {
        if let data = text.data(using: .utf8) {
            append(data)
        }
    }
}
