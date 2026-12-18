import UIKit

enum ControlChrome {
    static func gold(_ button: UIButton) {
        var config = button.configuration ?? .plain()
        config.baseForegroundColor = .white
        config.background.backgroundColor = BatyrPalette.buttonGold
        config.background.cornerRadius = 12
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12)
        config.titleAlignment = .center
        config.titleLineBreakMode = .byWordWrapping
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 16)
            return outgoing
        }
        button.configuration = config
    }

    static func capsule(_ button: UIButton, insets: NSDirectionalEdgeInsets) {
        var config = button.configuration ?? .plain()
        config.baseForegroundColor = .white
        config.background.backgroundColor = BatyrPalette.menuBlack
        config.background.cornerRadius = 22
        config.background.strokeColor = BatyrPalette.menuStroke
        config.background.strokeWidth = 1
        config.contentInsets = insets
        config.imagePlacement = .leading
        config.imagePadding = 8
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .boldSystemFont(ofSize: 14)
            return outgoing
        }
        button.configuration = config
    }

    static func menuPanel(_ view: UIView) {
        view.backgroundColor = BatyrPalette.menuPanel
        view.layer.cornerRadius = 12
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.white.withAlphaComponent(0.15).cgColor
        view.clipsToBounds = true
    }

    static func field(_ button: UIButton, title: String, enabled: Bool, open: Bool) {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.baseForegroundColor = .white
        config.background.backgroundColor = BatyrPalette.field
        config.background.cornerRadius = 8
        config.background.strokeColor = BatyrPalette.fieldStroke
        config.background.strokeWidth = 1
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 12)
        config.image = UIImage(systemName: open ? "chevron.up" : "chevron.down")
        config.imagePlacement = .trailing
        config.imagePadding = 8
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 12, weight: .bold)
        config.titleLineBreakMode = .byTruncatingTail
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = .systemFont(ofSize: 16)
            return outgoing
        }
        button.configuration = config
        button.alpha = enabled ? 1 : 0.6
        button.isEnabled = enabled
    }

    static func flag(_ name: String) -> UIImage? {
        guard let image = UIImage(named: name) else { return nil }
        let side: CGFloat = 24
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side))
        return renderer.image { _ in
            UIBezierPath(ovalIn: CGRect(x: 0, y: 0, width: side, height: side)).addClip()
            image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
    }
}

extension UIViewController {
    func presentNotice(_ message: String) {
        guard !message.isEmpty, presentedViewController == nil else { return }
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .cancel))
        present(alert, animated: true)
    }
}
