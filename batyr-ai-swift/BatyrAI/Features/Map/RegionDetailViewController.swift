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
        backButton.tintColor = BatyrPalette.titleGold
        backButton.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 120
        tableView.contentInset = UIEdgeInsets(top: 56, left: 0, bottom: 24, right: 0)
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
            cell.configure(event)
            return cell
        case nil:
            return UITableViewCell()
        }
    }

    private func reportClose() {
        guard !reported, let item else { return }
        reported = true
        detailDelegate?.regionDetailViewController(self, didClose: item)
    }
}
