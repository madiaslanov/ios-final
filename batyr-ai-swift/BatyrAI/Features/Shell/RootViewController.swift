import UIKit

final class RootNavigationController: UINavigationController {
    var context: AppContext?
    override var prefersStatusBarHidden: Bool { true }
    override var childForStatusBarHidden: UIViewController? { nil }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var childForHomeIndicatorAutoHidden: UIViewController? { nil }

    override func viewDidLoad() {
        super.viewDidLoad()
        setNavigationBarHidden(true, animated: false)
        overrideUserInterfaceStyle = .light
    }
}

final class RootViewController: UIViewController {
    private var sizedBar = false
    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }

    @IBOutlet private var photoContainer: UIView!
    @IBOutlet private var homeContainer: UIView!
    @IBOutlet private var mapContainer: UIView!
    @IBOutlet private var barHeight: NSLayoutConstraint!
    @IBOutlet private var photoButton: UIButton!
    @IBOutlet private var batyrButton: UIButton!
    @IBOutlet private var mapButton: UIButton!
    @IBOutlet private var dividerA: UIView!
    @IBOutlet private var dividerB: UIView!
    @IBOutlet private var navBar: UIView!
    @IBOutlet private var splashView: UIView!
    @IBOutlet private var splashStatusLabel: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        navBar.backgroundColor = BatyrPalette.gold
        navBar.clipsToBounds = true
        dividerA.backgroundColor = BatyrPalette.goldDark.withAlphaComponent(0.5)
        dividerB.backgroundColor = BatyrPalette.goldDark.withAlphaComponent(0.5)
        splashView.backgroundColor = BatyrPalette.modalBrown
        splashStatusLabel.textColor = BatyrPalette.cream.withAlphaComponent(0.86)
        let language = (navigationController as? RootNavigationController)?.context?.settings.language ?? .ru
        splashStatusLabel.text = Strings.t("loading", language: language)
        show(.batyr)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1300))
            UIView.animate(withDuration: 0.5, animations: {
                self.splashView.alpha = 0
            }, completion: { _ in
                self.splashView.isHidden = true
            })
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if splashView.isHidden {
            view.bringSubviewToFront(navBar)
        } else {
            view.bringSubviewToFront(splashView)
        }
        guard !sizedBar, view.bounds.height > 0 else { return }
        sizedBar = true
        barHeight.constant = view.bounds.height >= 850 ? 109 : 80
        mapContainer.clipsToBounds = true
        homeContainer.clipsToBounds = false
        photoContainer.clipsToBounds = true
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard let context = (navigationController as? RootNavigationController)?.context else { return }
        if let photo = segue.destination as? PhotoViewController { photo.context = context }
        if let home = segue.destination as? HomeViewController { home.context = context }
        if let map = segue.destination as? MapViewController { map.context = context }
    }

    func open(_ url: URL) {
        guard let next = AppLink.tab(for: url) else { return }
        show(next)
    }

    func refreshCredits() {
        guard let context = (navigationController as? RootNavigationController)?.context else { return }
        Task {
            await context.home.refreshCredits(language: context.settings.language, initData: context.settings.telegramInitData)
        }
    }

    @IBAction private func tabTapped(_ sender: UIButton) {
        let tabs = AppTab.allCases
        guard tabs.indices.contains(sender.tag) else { return }
        show(tabs[sender.tag])
    }

    private func show(_ next: AppTab) {
        photoContainer.isHidden = next != .photo
        homeContainer.isHidden = next != .batyr
        mapContainer.isHidden = next != .map
        let language = (navigationController as? RootNavigationController)?.context?.settings.language ?? .ru
        style(photoButton, title: Strings.t("navPhoto", language: language), image: "nav-photo", active: next == .photo)
        style(batyrButton, title: Strings.t("navBatyr", language: language), image: "nav-batyr", active: next == .batyr)
        style(mapButton, title: Strings.t("navMap", language: language), image: "nav-map", active: next == .map)
    }

    private func style(_ button: UIButton, title: String, image: String, active: Bool) {
        var config = UIButton.Configuration.plain()
        config.imagePlacement = .top
        config.imagePadding = 2
        config.image = fittedIcon(named: image, active: active)
        config.baseForegroundColor = .white
        config.background.cornerRadius = 0
        config.cornerStyle = .fixed
        config.background.backgroundColor = .clear
        config.contentInsets = NSDirectionalEdgeInsets(top: active ? 0 : 8, leading: 0, bottom: 4, trailing: 0)
        if active {
            var attributes = AttributeContainer()
            attributes.font = .systemFont(ofSize: 16, weight: .medium)
            attributes.foregroundColor = UIColor.white
            config.attributedTitle = AttributedString(title, attributes: attributes)
        }
        button.configuration = config
        button.backgroundColor = active ? BatyrPalette.goldDark : .clear
        button.clipsToBounds = true
        button.setContentHuggingPriority(.defaultLow, for: .horizontal)
        button.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        button.accessibilityLabel = title
    }

    private func fittedIcon(named name: String, active: Bool) -> UIImage? {
        guard let image = UIImage(named: name) else { return nil }
        let size = active ? CGSize(width: 64, height: 68) : CGSize(width: 60, height: 64)
        let renderer = UIGraphicsImageRenderer(size: size)
        let fitted = renderer.image { _ in
            let aspect = image.size.width / max(image.size.height, 1)
            let target = size.width / size.height
            let rect: CGRect
            if aspect > target {
                let height = size.width / aspect
                rect = CGRect(x: 0, y: (size.height - height) / 2, width: size.width, height: height)
            } else {
                let width = size.height * aspect
                rect = CGRect(x: (size.width - width) / 2, y: 0, width: width, height: size.height)
            }
            image.draw(in: rect)
        }
        return fitted.withRenderingMode(.alwaysOriginal)
    }
}
