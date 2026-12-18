import UIKit

enum ControlChrome {
    static func gold(_ button: UIButton) {
        button.configuration = nil
        button.backgroundColor = BatyrPalette.buttonGold
        button.setTitleColor(.white, for: .normal)
        button.setTitleColor(.white, for: .disabled)
        button.titleLabel?.font = .systemFont(ofSize: 16)
        button.titleLabel?.numberOfLines = 2
        button.titleLabel?.textAlignment = .center
        button.layer.cornerRadius = 12
        button.clipsToBounds = true
    }

    static func capsule(_ button: UIButton) {
        button.configuration = nil
        button.backgroundColor = BatyrPalette.menuBlack
        button.setTitleColor(.white, for: .normal)
        button.titleLabel?.font = .boldSystemFont(ofSize: 14)
        button.layer.cornerRadius = 22
        button.layer.borderWidth = 1
        button.layer.borderColor = BatyrPalette.menuStroke.cgColor
        button.clipsToBounds = true
    }

    static func menuPanel(_ view: UIView) {
        view.backgroundColor = BatyrPalette.menuPanel
        view.layer.cornerRadius = 12
        view.layer.borderWidth = 1
        view.layer.borderColor = UIColor.white.withAlphaComponent(0.15).cgColor
        view.clipsToBounds = true
    }

    static func field(_ button: UIButton, title: String, enabled: Bool) {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.baseForegroundColor = .white
        config.background.backgroundColor = BatyrPalette.field
        config.background.cornerRadius = 8
        config.background.strokeColor = BatyrPalette.fieldStroke
        config.background.strokeWidth = 1
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 28)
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
