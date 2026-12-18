import Foundation

@MainActor
final class AppContext {
    let settings = AppSettings()
    let photo = PhotoModel()
    let home = BatyrHomeModel()
    let map = MapModel()
}
