import UIKit

final class EventCell: UITableViewCell {
    @IBOutlet private var cardView: UIView!
    @IBOutlet private var titleLabel: UILabel!
    @IBOutlet private var bodyLabel: UILabel!

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        cardView.backgroundColor = BatyrPalette.cream.withAlphaComponent(0.9)
        cardView.layer.cornerRadius = 8
        cardView.layer.borderWidth = 1
        cardView.layer.borderColor = MapColors.stroke.cgColor
        titleLabel.font = .boldSystemFont(ofSize: 16)
        bodyLabel.font = .systemFont(ofSize: 14)
        titleLabel.textColor = MapColors.ink
        bodyLabel.textColor = MapColors.ink
        titleLabel.numberOfLines = 0
        bodyLabel.numberOfLines = 0
    }

    func configure(_ event: HistoricalEvent) {
        titleLabel.text = "\(event.name) (\(event.period))"
        bodyLabel.text = event.description
    }
}
