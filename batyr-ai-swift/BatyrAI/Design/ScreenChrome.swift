import UIKit

enum ScreenChrome {
    static var top: CGFloat {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first { $0.isKeyWindow } ?? scenes.first?.windows.first
        let value = window?.safeAreaInsets.top ?? 0
        return value > 0 ? value : 20
    }
}
