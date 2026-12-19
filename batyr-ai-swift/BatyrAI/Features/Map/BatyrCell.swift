import Kingfisher
import UIKit

final class BatyrCell: UITableViewCell {
    @IBOutlet private var cardView: UIView!
    @IBOutlet private var portraitView: UIImageView!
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
        portraitView.tintColor = MapColors.ink
        portraitView.backgroundColor = BatyrPalette.cream
        portraitView.layer.cornerRadius = 40
        portraitView.clipsToBounds = true
        portraitView.layer.borderWidth = 2
        portraitView.layer.borderColor = MapColors.divider.cgColor
        portraitView.contentMode = .scaleAspectFill
        titleLabel.font = .boldSystemFont(ofSize: 16)
        bodyLabel.font = .systemFont(ofSize: 14)
        titleLabel.textColor = MapColors.ink
        bodyLabel.textColor = MapColors.ink
        titleLabel.numberOfLines = 0
        bodyLabel.numberOfLines = 0
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        portraitView.kf.cancelDownloadTask()
        portraitView.image = UIImage(systemName: "person.fill")
    }

    func configure(_ batyr: RegionBatyr) {
        titleLabel.text = "\(batyr.name) (\(batyr.years))"
        bodyLabel.text = batyr.description
        let placeholder = UIImage(systemName: "person.fill")
        portraitView.image = placeholder
        guard let raw = batyr.image, let url = URL(string: raw) else { return }
        portraitView.kf.setImage(with: ServerEndpoint.reachable(url), placeholder: placeholder)
    }
}
