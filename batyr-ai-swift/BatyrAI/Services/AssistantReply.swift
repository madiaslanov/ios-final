import Foundation

struct AssistantReply: Decodable {
    let userText: String
    let assistantText: String
    let audioBase64: String
}
