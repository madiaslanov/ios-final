import UIKit

@MainActor
protocol RegionDetailViewControllerDelegate: AnyObject {
    func regionDetailViewController(_ controller: RegionDetailViewController, didClose item: RegionDetailItem)
}

enum RegionDetailItem: Equatable {
    case batyr(RegionBatyr)
    case event(HistoricalEvent)
}

final class RegionDetailViewController: UIViewController, UITableViewDataSource {
    private var item: RegionDetailItem?
    private weak var detailDelegate: RegionDetailViewControllerDelegate?
    private var reported = false
    private var appliedPageHeight: CGFloat = 0
    private var updatingPageHeight = false

    @IBOutlet private var tableView: UITableView!
    @IBOutlet private var panelOverlay: UIView!
    @IBOutlet private var backButton: UIButton!

    func attach(item: RegionDetailItem, delegate: RegionDetailViewControllerDelegate?) {
        self.item = item
        detailDelegate = delegate
    }

    override var prefersStatusBarHidden: Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        panelOverlay.backgroundColor = MapColors.panel
        view.backgroundColor = .black
        styleBackButton()
        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = isEvent ? 420 : 120
        tableView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: isEvent ? 0 : 28, right: 0)
        view.bringSubviewToFront(backButton)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if isEvent {
            updateEventPageHeight()
            return
        }
        let bottom = max(view.safeAreaInsets.bottom, 16)
        guard tableView.contentInset.bottom != bottom else { return }
        tableView.contentInset.bottom = bottom
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent { reportClose() }
    }

    @IBAction private func closeTapped() {
        reportClose()
        navigationController?.popViewController(animated: true)
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        item == nil ? 0 : 1
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch item {
        case .batyr(let batyr):
            let cell = tableView.dequeueReusableCell(withIdentifier: "Batyr", for: indexPath) as! BatyrCell
            cell.configure(batyr)
            return cell
        case .event(let event):
            let cell = tableView.dequeueReusableCell(withIdentifier: "Event", for: indexPath) as! EventCell
            cell.configure(event, asPage: true, minimumHeight: eventPageHeight)
            return cell
        case nil:
            return UITableViewCell()
        }
    }

    private var isEvent: Bool {
        if case .event = item { return true }
        return false
    }

    private var eventPageHeight: CGFloat {
        let available = tableView.bounds.height - tableView.adjustedContentInset.top - tableView.adjustedContentInset.bottom
        return max(available, 0)
    }

    private func updateEventPageHeight() {
        guard !updatingPageHeight else { return }
        let available = eventPageHeight
        guard available > 1, abs(appliedPageHeight - available) > 1 else { return }
        guard let cell = tableView.cellForRow(at: IndexPath(row: 0, section: 0)) as? EventCell else { return }
        appliedPageHeight = available
        cell.setPageMinimumHeight(available)
        updatingPageHeight = true
        tableView.beginUpdates()
        tableView.endUpdates()
        updatingPageHeight = false
    }

    private func styleBackButton() {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "chevron.left")
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(pointSize: 17, weight: .semibold)
        config.baseForegroundColor = .white
        config.background.backgroundColor = BatyrPalette.buttonGold
        config.background.cornerRadius = 22
        config.contentInsets = NSDirectionalEdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 8)
        backButton.configuration = config
        let stored = UserDefaults.standard.string(forKey: "batyr.uiLanguage") ?? ""
        let language = AppLanguage(rawValue: stored) ?? .ru
        backButton.accessibilityLabel = Strings.t("back", language: language)
    }

    private func reportClose() {
        guard !reported, let item else { return }
        reported = true
        detailDelegate?.regionDetailViewController(self, didClose: item)
    }
}
