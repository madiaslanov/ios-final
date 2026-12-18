import Foundation

enum AppLink {
    static func tab(for url: URL) -> AppTab? {
        switch url.host ?? url.lastPathComponent {
        case "generatePhoto":
            return .photo
        case "mapOfBatyrs":
            return .map
        default:
            return nil
        }
    }
}
