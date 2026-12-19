import UIKit

final class EventCell: UITableViewCell {
    @IBOutlet private var cardView: UIView!
    @IBOutlet private var titleLabel: UILabel!
    @IBOutlet private var bodyLabel: UILabel!
    private var pageSpacer: UIView?
    private var minimumHeightConstraint: NSLayoutConstraint?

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

    func configure(_ event: HistoricalEvent, asPage: Bool = false, minimumHeight: CGFloat = 0) {
        guard let stack = titleLabel.superview as? UIStackView else { return }
        stack.spacing = asPage ? 14 : 6
        if asPage {
            applyCardInsets(top: 22, side: 22, bottom: 36)
        } else {
            applyCardInsets(top: 15, side: 15, bottom: 15)
        }
        absorbExtraSpace(asPage)
        setPageMinimumHeight(asPage ? minimumHeight : 0)
        cardView.backgroundColor = BatyrPalette.cream.withAlphaComponent(asPage ? 0.96 : 0.9)
        cardView.layer.borderWidth = 1
        cardView.layer.borderColor = MapColors.stroke.cgColor
        if asPage {
            titleLabel.attributedText = pageHeading(event)
            bodyLabel.attributedText = pageBody(event.description)
            return
        }
        titleLabel.attributedText = nil
        bodyLabel.attributedText = nil
        titleLabel.font = .boldSystemFont(ofSize: 16)
        bodyLabel.font = .systemFont(ofSize: 14)
        titleLabel.textColor = MapColors.ink
        bodyLabel.textColor = MapColors.ink
        titleLabel.text = "\(event.name) (\(event.period))"
        bodyLabel.text = event.description
    }

    func setPageMinimumHeight(_ height: CGFloat) {
        if let minimumHeightConstraint {
            minimumHeightConstraint.constant = height
            return
        }
        guard height > 0 else { return }
        let constraint = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: height)
        constraint.priority = .defaultHigh
        constraint.isActive = true
        minimumHeightConstraint = constraint
    }

    private func absorbExtraSpace(_ enabled: Bool) {
        guard let stack = titleLabel.superview as? UIStackView else { return }
        titleLabel.setContentHuggingPriority(enabled ? .required : .defaultLow, for: .vertical)
        bodyLabel.setContentHuggingPriority(enabled ? .required : .defaultLow, for: .vertical)
        titleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        bodyLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        if enabled, pageSpacer == nil {
            let spacer = UIView()
            spacer.translatesAutoresizingMaskIntoConstraints = false
            spacer.setContentHuggingPriority(.init(1), for: .vertical)
            spacer.setContentCompressionResistancePriority(.init(1), for: .vertical)
            stack.addArrangedSubview(spacer)
            pageSpacer = spacer
        }
        pageSpacer?.isHidden = !enabled
    }

    private func applyCardInsets(top: CGFloat, side: CGFloat, bottom: CGFloat) {
        guard let stack = titleLabel.superview else { return }
        for constraint in cardView.constraints where constraint.firstItem === stack {
            switch constraint.firstAttribute {
            case .leading:
                constraint.constant = side
            case .trailing:
                constraint.constant = -side
            case .top:
                constraint.constant = top
            case .bottom:
                constraint.constant = -bottom
            default:
                break
            }
        }
    }

    private func pageHeading(_ event: HistoricalEvent) -> NSAttributedString {
        let heading = NSMutableAttributedString()
        if !event.period.isEmpty {
            let periodStyle = NSMutableParagraphStyle()
            periodStyle.paragraphSpacing = 8
            heading.append(NSAttributedString(string: event.period + "\n", attributes: [
                .font: UIFont.systemFont(ofSize: 15, weight: .semibold),
                .foregroundColor: MapColors.ink,
                .paragraphStyle: periodStyle
            ]))
        }
        heading.append(NSAttributedString(string: event.name, attributes: [
            .font: UIFont.systemFont(ofSize: 26, weight: .bold),
            .foregroundColor: MapColors.ink
        ]))
        return heading
    }

    private func pageBody(_ text: String) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 5
        return NSAttributedString(string: text, attributes: [
            .font: UIFont.systemFont(ofSize: 17),
            .foregroundColor: MapColors.ink,
            .paragraphStyle: paragraph
        ])
    }
}
