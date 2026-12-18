import UIKit

final class MapTextCell: UITableViewCell {
    @IBOutlet private var messageLabel: UILabel!
    @IBOutlet private var ruleView: UIView!

    override func awakeFromNib() {
        super.awakeFromNib()
        backgroundColor = .clear
        contentView.backgroundColor = .clear
        selectionStyle = .none
        messageLabel.numberOfLines = 0
        ruleView.backgroundColor = MapColors.divider
    }

    func show(text: String, font: UIFont, color: UIColor, alignment: NSTextAlignment, rule: Bool) {
        messageLabel.text = text
        messageLabel.font = font
        messageLabel.textColor = color
        messageLabel.textAlignment = alignment
        ruleView.isHidden = !rule
    }
}
