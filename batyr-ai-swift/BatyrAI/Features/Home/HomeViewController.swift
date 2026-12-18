import UIKit

final class HomeViewController: UIViewController {
    var context: AppContext?
    private let relay = ObservationRelay()
    private var themeOpen = false
    private var languageOpen = false

    @IBOutlet private var backgroundView: UIImageView!
    @IBOutlet private var themeButton: UIButton!
    @IBOutlet private var languageButton: UIButton!
    @IBOutlet private var themeMenu: UIStackView!
    @IBOutlet private var languageMenu: UIStackView!
    @IBOutlet private var characterView: UIImageView!
    @IBOutlet private var themeKZButton: UIButton!
    @IBOutlet private var themeRUButton: UIButton!
    @IBOutlet private var themeENButton: UIButton!
    @IBOutlet private var languageKZButton: UIButton!
    @IBOutlet private var languageRUButton: UIButton!
    @IBOutlet private var languageENButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        ControlChrome.capsule(themeButton, insets: NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 0, trailing: 16))
        ControlChrome.capsule(languageButton, insets: NSDirectionalEdgeInsets(top: 0, leading: 10, bottom: 0, trailing: 10))
        ControlChrome.menuPanel(themeMenu)
        ControlChrome.menuPanel(languageMenu)
        characterView.isUserInteractionEnabled = true
        characterView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(characterTapped)))
        characterView.contentMode = .scaleAspectFit
        characterView.layer.shadowColor = UIColor.black.cgColor
        characterView.layer.shadowOpacity = 0.28
        characterView.layer.shadowRadius = 18
        characterView.layer.shadowOffset = CGSize(width: 0, height: 10)
        [themeKZButton, themeRUButton, themeENButton, languageKZButton, languageRUButton, languageENButton].forEach {
            $0.contentHorizontalAlignment = .leading
        }
        relay.watch { [weak self] in self?.render() }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let aspect = 1024.0 / 1536.0
        let fitted = min(characterView.bounds.width, characterView.bounds.height * aspect)
        let nudge = fitted * (context?.settings.theme.horizontalNudge ?? 0)
        characterView.transform = CGAffineTransform(translationX: nudge, y: 0)
    }

    @objc private func characterTapped() {
        guard let context else { return }
        let settings = context.settings
        Task {
            await context.home.ask(theme: settings.theme, interface: settings.language, initData: settings.telegramInitData)
        }
    }

    @IBAction private func toggleTheme() {
        themeOpen.toggle()
        themeMenu.isHidden = !themeOpen
        languageOpen = false
        languageMenu.isHidden = true
    }

    @IBAction private func toggleLanguage() {
        languageOpen.toggle()
        languageMenu.isHidden = !languageOpen
        themeOpen = false
        themeMenu.isHidden = true
    }

    @IBAction private func themeTapped(_ sender: UIButton) {
        let themes = CharacterTheme.allCases
        guard themes.indices.contains(sender.tag), let context else { return }
        context.settings.theme = themes[sender.tag]
        themeOpen = false
        themeMenu.isHidden = true
    }

    @IBAction private func languageTapped(_ sender: UIButton) {
        let languages = AppLanguage.allCases
        guard languages.indices.contains(sender.tag), let context else { return }
        context.settings.language = languages[sender.tag]
        languageOpen = false
        languageMenu.isHidden = true
    }

    private func menuRow(_ button: UIButton, title: String, image: UIImage?, selected: Bool, inset: CGFloat) {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.image = image
        config.imagePlacement = .leading
        config.imagePadding = 10
        config.baseForegroundColor = .white
        config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: inset, bottom: 0, trailing: inset)
        config.background.backgroundColor = selected ? BatyrPalette.menuSelect : .clear
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var outgoing = incoming
            outgoing.font = selected ? .boldSystemFont(ofSize: 14) : .systemFont(ofSize: 14)
            return outgoing
        }
        button.configuration = config
    }

    private func render() {
        guard let context else { return }
        let settings = context.settings
        backgroundView.image = UIImage(named: settings.theme.backgroundImage)
        characterView.image = UIImage(named: settings.theme.batyrImage)
        let listening = context.home.isRecording || context.home.isProcessing
        characterView.alpha = listening ? 0.72 : 1
        themeButton.setTitle("\(settings.theme.title(language: settings.language))   \(themeOpen ? "▲" : "▼")", for: .normal)
        languageButton.setImage(ControlChrome.flag("flag-\(settings.language.rawValue)"), for: .normal)
        languageButton.setTitle(languageOpen ? "▲" : "▼", for: .normal)
        let themeButtons = [themeKZButton, themeRUButton, themeENButton]
        for (index, theme) in CharacterTheme.allCases.enumerated() {
            guard themeButtons.indices.contains(index), let button = themeButtons[index] else { continue }
            menuRow(button, title: theme.title(language: settings.language), image: nil, selected: settings.theme == theme, inset: 16)
        }
        let languageButtons = [languageKZButton, languageRUButton, languageENButton]
        for (index, language) in AppLanguage.allCases.enumerated() {
            guard languageButtons.indices.contains(index), let button = languageButtons[index] else { continue }
            menuRow(button, title: language.shortTitle, image: ControlChrome.flag("flag-\(language.rawValue)"), selected: settings.language == language, inset: 14)
        }
        view.setNeedsLayout()
        if context.home.isAlertPresented {
            let message = context.home.alertMessage
            context.home.isAlertPresented = false
            presentNotice(message)
        }
    }
}
