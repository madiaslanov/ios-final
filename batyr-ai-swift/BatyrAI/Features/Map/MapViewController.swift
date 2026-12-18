import UIKit

final class MapViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    var context: AppContext?
    private let relay = ObservationRelay()
    private var rows: [MapEntry] = []
    private var appliedTheme: CharacterTheme?
    private var appliedLanguage: AppLanguage?

    @IBOutlet private var titleLabel: UILabel!
    @IBOutlet private var subtitleLabel: UILabel!
    @IBOutlet private var mapView: MapWebView!
    @IBOutlet private var mapHeight: NSLayoutConstraint!
    @IBOutlet private var tableView: UITableView!
    @IBOutlet private var panelOverlay: UIView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = BatyrPalette.cream
        titleLabel.textColor = BatyrPalette.titleGold
        subtitleLabel.textColor = MapColors.panelText
        titleLabel.shadowColor = UIColor.black.withAlphaComponent(0.9)
        subtitleLabel.shadowColor = UIColor.black.withAlphaComponent(0.9)
        titleLabel.shadowOffset = CGSize(width: 0, height: 2)
        subtitleLabel.shadowOffset = CGSize(width: 0, height: 2)
        panelOverlay.backgroundColor = MapColors.panel
        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 110
        mapView.onSelect = { [weak self] regionID in
            guard let self, let context = self.context else { return }
            context.map.select(regionID, language: context.settings.language, theme: context.settings.theme)
        }
        mapView.onHeight = { [weak self] height in
            guard let self else { return }
            let limit = self.mapView.bounds.width + 2
            guard height > 40, height <= limit, abs(self.mapHeight.constant - height) > 2 else { return }
            self.mapHeight.constant = height
        }
        relay.watch { [weak self] in self?.render() }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch rows[indexPath.row] {
        case .batyr(let batyr):
            let cell = tableView.dequeueReusableCell(withIdentifier: "Batyr", for: indexPath) as! BatyrCell
            cell.configure(batyr)
            return cell
        case .event(let event):
            let cell = tableView.dequeueReusableCell(withIdentifier: "Event", for: indexPath) as! EventCell
            cell.configure(event)
            return cell
        case .message(let text, let error, let italic):
            let cell = textCell(tableView, indexPath)
            let font = italic ? UIFont.italicSystemFont(ofSize: 16) : UIFont.boldSystemFont(ofSize: 16)
            cell.show(text: text, font: font, color: error ? MapColors.error : MapColors.panelText, alignment: .center, rule: false)
            return cell
        case .title(let text):
            let cell = textCell(tableView, indexPath)
            cell.show(text: text, font: .boldSystemFont(ofSize: 22), color: BatyrPalette.titleGold, alignment: .center, rule: false)
            return cell
        case .body(let text):
            let cell = textCell(tableView, indexPath)
            cell.show(text: text, font: .systemFont(ofSize: 16), color: MapColors.panelText, alignment: .natural, rule: false)
            return cell
        case .section(let text):
            let cell = textCell(tableView, indexPath)
            cell.show(text: text, font: .systemFont(ofSize: 18, weight: .semibold), color: MapColors.panelText, alignment: .natural, rule: true)
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let item: RegionDetailItem
        switch rows[indexPath.row] {
        case .batyr(let batyr):
            item = .batyr(batyr)
        case .event(let event):
            item = .event(event)
        default:
            return
        }
        guard let detail = storyboard?.instantiateViewController(withIdentifier: "Detail") as? RegionDetailViewController else { return }
        detail.attach(item: item, delegate: context?.map)
        navigationController?.pushViewController(detail, animated: true)
    }

    private func textCell(_ tableView: UITableView, _ indexPath: IndexPath) -> MapTextCell {
        tableView.dequeueReusableCell(withIdentifier: "Text", for: indexPath) as! MapTextCell
    }

    private func render() {
        guard let context else { return }
        titleLabel.text = Strings.t("mapTitle", language: context.settings.language)
        subtitleLabel.text = Strings.t("mapSubtitle", language: context.settings.language)
        syncMap(context)
        rows = MapEntries.make(
            region: context.map.region,
            loading: context.map.isLoading,
            error: context.map.errorMessage,
            language: context.settings.language
        )
        tableView.reloadData()
    }

    private func syncMap(_ context: AppContext) {
        let theme = context.settings.theme
        let language = context.settings.language
        if appliedTheme != theme {
            appliedTheme = theme
            appliedLanguage = language
            context.map.resetForThemeChange()
            mapView.load(theme: theme, language: language)
        } else if appliedLanguage != language {
            appliedLanguage = language
            mapView.applyLanguage(language, theme: theme)
            context.map.reloadSelected(language: language, theme: theme)
        }
    }
}
