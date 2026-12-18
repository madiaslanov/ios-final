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
        ControlChrome.capsule(themeButton)
        ControlChrome.capsule(languageButton)
        ControlChrome.menuPanel(themeMenu)
        ControlChrome.menuPanel(languageMenu)
        characterView.contentMode = .scaleAspectFit
        characterView.layer.shadowColor = UIColor.black.cgColor
        characterView.layer.shadowOpacity = 0.28
        characterView.layer.shadowRadius = 18
        characterView.layer.shadowOffset = CGSize(width: 0, height: 10)
        [themeKZButton, themeRUButton, themeENButton, languageKZButton, languageRUButton, languageENButton].forEach {
            $0.configuration = nil
            $0.setTitleColor(.white, for: .normal)
            $0.contentHorizontalAlignment = .left
            $0.titleLabel?.font = .systemFont(ofSize: 14)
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

    private func render() {
        guard let context else { return }
        let settings = context.settings
        backgroundView.image = UIImage(named: settings.theme.backgroundImage)
        characterView.image = UIImage(named: settings.theme.batyrImage)
        themeButton.setTitle("\(settings.theme.title(language: settings.language))  \(themeOpen ? "▲" : "▼")", for: .normal)
        languageButton.setImage(ControlChrome.flag("flag-\(settings.language.rawValue)"), for: .normal)
        languageButton.setTitle(languageOpen ? " ▲" : " ▼", for: .normal)
        let themeButtons = [themeKZButton, themeRUButton, themeENButton]
        for (index, theme) in CharacterTheme.allCases.enumerated() {
            guard themeButtons.indices.contains(index), let button = themeButtons[index] else { continue }
            button.setTitle(theme.title(language: settings.language), for: .normal)
            button.titleLabel?.font = settings.theme == theme ? .boldSystemFont(ofSize: 14) : .systemFont(ofSize: 14)
            button.backgroundColor = settings.theme == theme ? BatyrPalette.menuSelect : .clear
        }
        let languageButtons = [languageKZButton, languageRUButton, languageENButton]
        for (index, language) in AppLanguage.allCases.enumerated() {
            guard languageButtons.indices.contains(index), let button = languageButtons[index] else { continue }
            button.setTitle("  \(language.shortTitle)", for: .normal)
            button.setImage(ControlChrome.flag("flag-\(language.rawValue)"), for: .normal)
            button.titleLabel?.font = settings.language == language ? .boldSystemFont(ofSize: 14) : .systemFont(ofSize: 14)
            button.backgroundColor = settings.language == language ? BatyrPalette.menuSelect : .clear
        }
        view.setNeedsLayout()
        if context.home.isAlertPresented {
            let message = context.home.alertMessage
            context.home.isAlertPresented = false
            presentNotice(message)
        }
    }
}
