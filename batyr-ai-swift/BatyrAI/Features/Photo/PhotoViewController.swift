import Kingfisher
import PhotosUI
import UIKit

final class PhotoViewController: UIViewController, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    var context: AppContext?
    private let relay = ObservationRelay()
    private var genderOpen = false
    private var tooltipOpen = false

    @IBOutlet private var titleLabel: UILabel!
    @IBOutlet private var tooltipLabel: UILabel!
    @IBOutlet private var uploadStack: UIStackView!
    @IBOutlet private var previewView: UIImageView!
    @IBOutlet private var uploadButton: UIButton!
    @IBOutlet private var uploadSide: NSLayoutConstraint!
    @IBOutlet private var resultSide: NSLayoutConstraint!
    @IBOutlet private var typeLabel: UILabel!
    @IBOutlet private var genderButton: UIButton!
    @IBOutlet private var genderMenu: UIStackView!
    @IBOutlet private var maleButton: UIButton!
    @IBOutlet private var femaleButton: UIButton!
    @IBOutlet private var clearButton: UIButton!
    @IBOutlet private var generateButton: UIButton!
    @IBOutlet private var resultStack: UIStackView!
    @IBOutlet private var resultMessageLabel: UILabel!
    @IBOutlet private var resultSpinner: UIActivityIndicatorView!
    @IBOutlet private var resultImageView: UIImageView!
    @IBOutlet private var savedLabel: UILabel!
    @IBOutlet private var downloadButton: UIButton!
    @IBOutlet private var anotherButton: UIButton!

    override func viewDidLoad() {
        super.viewDidLoad()
        titleLabel.textColor = BatyrPalette.titleGold
        titleLabel.font = .boldSystemFont(ofSize: 26)
        titleLabel.shadowColor = UIColor.black.withAlphaComponent(0.9)
        titleLabel.shadowOffset = CGSize(width: 0, height: 2)
        typeLabel.textColor = UIColor(white: 0.94, alpha: 1)
        resultMessageLabel.textColor = .white
        savedLabel.textColor = .white
        tooltipLabel.textColor = .white
        tooltipLabel.backgroundColor = UIColor(white: 0.2, alpha: 1)
        tooltipLabel.layer.cornerRadius = 6
        tooltipLabel.clipsToBounds = true
        previewView.layer.cornerRadius = 8
        previewView.layer.borderWidth = 2
        previewView.layer.borderColor = BatyrPalette.buttonGold.cgColor
        previewView.clipsToBounds = true
        resultImageView.layer.cornerRadius = 12
        resultImageView.clipsToBounds = true
        resultImageView.contentMode = .scaleAspectFit
        resultImageView.setContentHuggingPriority(.defaultLow, for: .horizontal)
        resultImageView.setContentHuggingPriority(.defaultLow, for: .vertical)
        resultImageView.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        resultImageView.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        resultSpinner.color = .white
        genderMenu.backgroundColor = BatyrPalette.fieldMenu
        genderMenu.layer.cornerRadius = 8
        genderMenu.layer.borderWidth = 1
        genderMenu.layer.borderColor = BatyrPalette.fieldStroke.cgColor
        genderMenu.clipsToBounds = true
        [clearButton, generateButton, downloadButton, anotherButton].forEach {
            ControlChrome.gold($0)
            $0.clipsToBounds = true
            $0.titleLabel?.adjustsFontSizeToFitWidth = true
            $0.titleLabel?.minimumScaleFactor = 0.7
            $0.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        }
        uploadButton.setImage(nil, for: .normal)
        [maleButton, femaleButton].forEach {
            var config = UIButton.Configuration.plain()
            config.baseForegroundColor = .white
            config.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 12, bottom: 0, trailing: 12)
            config.titleAlignment = .center
            config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
                var outgoing = incoming
                outgoing.font = .systemFont(ofSize: 16)
                return outgoing
            }
            $0.configuration = config
        }
        relay.watch { [weak self] in self?.render() }
        guard let context else { return }
        context.photo.resumeIfNeeded(language: context.settings.language, initData: context.settings.telegramInitData)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let fitted = min(view.bounds.width - 48, view.bounds.height * 0.34)
        let side = min(280, max(140, fitted)).rounded()
        guard abs(uploadSide.constant - side) > 0.5 else { return }
        uploadSide.constant = side
        resultSide.constant = side
    }

    @IBAction private func toggleTooltip() {
        tooltipOpen.toggle()
        tooltipLabel.isHidden = !tooltipOpen
    }

    @IBAction private func uploadTapped() {
        guard let context else { return }
        let sheet = UIAlertController(title: Strings.t("uploadLabel", language: context.settings.language), message: nil, preferredStyle: .actionSheet)
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            sheet.addAction(UIAlertAction(title: Strings.t("uploadCamera", language: context.settings.language), style: .default) { [weak self] _ in
                self?.openCamera()
            })
        }
        sheet.addAction(UIAlertAction(title: Strings.t("uploadLibrary", language: context.settings.language), style: .default) { [weak self] _ in
            self?.openLibrary()
        })
        sheet.addAction(UIAlertAction(title: Strings.t("clear", language: context.settings.language), style: .cancel))
        sheet.popoverPresentationController?.sourceView = uploadButton
        present(sheet, animated: true)
    }

    @IBAction private func toggleGender() {
        guard let context, context.photo.preview == nil, !context.photo.loading else { return }
        genderOpen.toggle()
        genderMenu.isHidden = !genderOpen
    }

    @IBAction private func genderTapped(_ sender: UIButton) {
        guard let context else { return }
        context.photo.gender = sender.tag == 0 ? .male : .female
        genderOpen = false
        genderMenu.isHidden = true
    }

    @IBAction private func clearTapped() {
        context?.photo.clear()
    }

    @IBAction private func generateTapped() {
        guard let context else { return }
        Task { await context.photo.generate(language: context.settings.language, initData: context.settings.telegramInitData) }
    }

    @IBAction private func downloadTapped() {
        guard let context else { return }
        Task { await context.photo.download(language: context.settings.language) }
    }

    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)
        guard let provider = results.first?.itemProvider, provider.canLoadObject(ofClass: UIImage.self) else { return }
        provider.loadObject(ofClass: UIImage.self) { [weak self] object, _ in
            guard let image = object as? UIImage, let data = image.jpegData(compressionQuality: 0.9) else { return }
            Task { @MainActor in self?.context?.photo.adopt(data) }
        }
    }

    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        if let image = info[.originalImage] as? UIImage, let data = image.jpegData(compressionQuality: 0.9) {
            context?.photo.adopt(data)
        }
        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    private func openCamera() {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraCaptureMode = .photo
        picker.delegate = self
        present(picker, animated: true)
    }

    private func openLibrary() {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = 1
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = self
        present(picker, animated: true)
    }

    private func render() {
        guard let context else { return }
        let model = context.photo
        let language = context.settings.language
        titleLabel.text = Strings.t("beBatyr", language: language)
        tooltipLabel.text = Strings.t("photoTooltip", language: language)
        typeLabel.text = Strings.t("chooseBatyrType", language: language)
        clearButton.setTitle(Strings.t("clear", language: language), for: .normal)
        let generateTitle = model.loading ? Strings.t("loading", language: language) : Strings.t("becomeBatyr", language: language)
        generateButton.setTitle(generateTitle, for: .normal)
        downloadButton.setTitle(Strings.t("downloadPhoto", language: language), for: .normal)
        anotherButton.setTitle(Strings.t("uploadAnotherPhoto", language: language), for: .normal)
        maleButton.setTitle(Strings.t(BatyrGender.male.titleKey, language: language), for: .normal)
        femaleButton.setTitle(Strings.t(BatyrGender.female.titleKey, language: language), for: .normal)
        let genderEnabled = model.preview == nil && !model.loading
        ControlChrome.field(genderButton, title: Strings.t(model.gender.titleKey, language: language), enabled: genderEnabled, open: genderOpen)
        if !genderEnabled {
            genderOpen = false
            genderMenu.isHidden = true
        }
        let uploading = model.step == .upload
        uploadStack.isHidden = !uploading
        resultStack.isHidden = uploading
        previewView.isHidden = model.preview == nil
        uploadButton.isHidden = model.preview != nil
        previewView.image = model.preview
        generateButton.isEnabled = model.photoData != nil && !model.loading
        generateButton.alpha = generateButton.isEnabled ? 1 : 0.55
        let ready = !model.loading && (model.resultURL != nil || model.resultImage != nil)
        downloadButton.superview?.isHidden = !ready
        savedLabel.isHidden = model.savedNotice.isEmpty
        savedLabel.text = model.savedNotice
        if model.loading {
            resultSpinner.startAnimating()
            resultMessageLabel.text = model.loadingMessage.isEmpty ? Strings.t("generatingMessage", language: language) : model.loadingMessage
            resultImageView.isHidden = true
        } else {
            resultSpinner.stopAnimating()
            resultMessageLabel.text = ready ? Strings.t("photoReadyMessage", language: language) : ""
            resultImageView.isHidden = false
            resultImageView.superview?.isHidden = false
            if let image = model.resultImage {
                resultImageView.image = image
            } else if let url = model.resultURL {
                model.loadResultIfNeeded()
                resultImageView.kf.setImage(with: url)
            }
        }
        if model.isAlertPresented {
            let message = model.alertMessage
            model.isAlertPresented = false
            presentNotice(message)
        }
    }
}
