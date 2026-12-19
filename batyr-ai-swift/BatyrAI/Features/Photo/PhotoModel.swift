import Foundation
import Observation
import UIKit

@MainActor
@Observable
final class PhotoModel {
    var step: PhotoStep = .upload
    var preview: UIImage?
    var photoData: Data?
    var resultURL: URL?
    var resultImage: UIImage?
    var savedNotice = ""
    var loading = false
    var loadingMessage = ""
    var gender: BatyrGender = .male
    var alertMessage = ""
    var isAlertPresented = false

    private var jobID: String?
    private var pollTask: Task<Void, Never>?
    private var resultTask: Task<Void, Never>?
    private var attemptedResultLoad = false
    private var pendingJobID: String?
    private let defaults = UserDefaults.standard

    init() {
        restore()
    }

    func adopt(_ data: Data) {
        clear(keepGender: true)
        let jpeg = Self.jpegData(from: data)
        photoData = jpeg
        preview = UIImage(data: jpeg)
        step = .upload
        if let previewData = preview?.jpegData(compressionQuality: 0.8) {
            try? previewData.write(to: Self.previewFile, options: .atomic)
        }
    }

    func clear() {
        clear(keepGender: false)
    }

    func generate(language: AppLanguage, initData: String) async {
        guard let photoData, !loading else { return }
        step = .result
        loading = true
        resultURL = nil
        resultImage = nil
        savedNotice = ""
        loadingMessage = Strings.t("generatingMessage", language: language)
        PortraitDelivery.prepareNotifications()
        defaults.removeObject(forKey: Self.jobKey)
        defaults.removeObject(forKey: Self.resultKey)
        do {
            let id = try await client(language: language, initData: initData).startFaceSwap(photo: photoData, gender: gender)
            jobID = id
            defaults.set(id, forKey: Self.jobKey)
            beginPolling(jobID: id, language: language, initData: initData)
        } catch {
            present(error.localizedDescription)
            clear()
        }
    }

    func resumeIfNeeded(language: AppLanguage, initData: String) {
        guard let pendingJobID else { return }
        self.pendingJobID = nil
        loadingMessage = Strings.t("generatingMessage", language: language)
        beginPolling(jobID: pendingJobID, language: language, initData: initData)
    }

    private func beginPolling(jobID: String, language: AppLanguage, initData: String) {
        pollTask?.cancel()
        let started = Date()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))
                guard let self, !Task.isCancelled else { return }
                if Date().timeIntervalSince(started) > 180 {
                    self.present(Strings.t("errorTimeout", language: language))
                    self.clear()
                    return
                }
                do {
                    let status = try await self.client(language: language, initData: initData).taskStatus(jobID: jobID)
                    if let message = status.message, !message.isEmpty {
                        self.loadingMessage = message
                    }
                    if status.status == "completed", let rawURL = status.resultURL {
                        let url = ServerEndpoint.reachable(rawURL)
                        self.resultURL = url
                        self.loading = false
                        self.defaults.set(url.absoluteString, forKey: Self.resultKey)
                        self.defaults.removeObject(forKey: Self.jobKey)
                        self.loadingMessage = Strings.t("photoReadyMessage", language: language)
                        await self.deliver(url, language: language)
                        return
                    }
                    if status.status == "failed" {
                        self.present(status.error ?? Strings.t("errorUnknown", language: language))
                        self.clear()
                        return
                    }
                } catch {
                    if Self.isCancellation(error) { return }
                    self.present(error.localizedDescription)
                    self.clear()
                    return
                }
            }
        }
    }

    private func clear(keepGender: Bool) {
        pollTask?.cancel()
        pollTask = nil
        resultTask?.cancel()
        resultTask = nil
        attemptedResultLoad = false
        step = .upload
        preview = nil
        photoData = nil
        resultURL = nil
        resultImage = nil
        savedNotice = ""
        loading = false
        loadingMessage = ""
        jobID = nil
        pendingJobID = nil
        if !keepGender {
            gender = .male
        }
        defaults.removeObject(forKey: Self.jobKey)
        defaults.removeObject(forKey: Self.resultKey)
        try? FileManager.default.removeItem(at: Self.previewFile)
        try? FileManager.default.removeItem(at: Self.resultFile)
    }

    func loadResultIfNeeded() {
        guard resultImage == nil, resultURL != nil, !attemptedResultLoad else { return }
        attemptedResultLoad = true
        resultTask = Task { [weak self] in
            guard let self else { return }
            defer { self.resultTask = nil }
            guard let image = try? await self.fetchImage() else { return }
            self.resultImage = image
            if let data = image.jpegData(compressionQuality: 0.9) {
                try? data.write(to: Self.resultFile, options: .atomic)
            }
        }
    }

    private func restore() {
        let storedResult = defaults.string(forKey: Self.resultKey)
        let storedJob = defaults.string(forKey: Self.jobKey)
        let storedPreview = UIImage(data: (try? Data(contentsOf: Self.previewFile)) ?? Data())
        if let storedResult, let url = URL(string: storedResult), storedPreview != nil {
            preview = storedPreview
            resultURL = ServerEndpoint.reachable(url)
            resultImage = UIImage(data: (try? Data(contentsOf: Self.resultFile)) ?? Data())
            step = .result
            loading = false
            savedNotice = ""
            return
        }
        if let storedJob {
            jobID = storedJob
            pendingJobID = storedJob
            preview = storedPreview
            step = .result
            loading = true
        }
    }

    func download(language: AppLanguage) async {
        do {
            let image: UIImage?
            if let resultImage {
                image = resultImage
            } else {
                image = try await fetchImage()
            }
            guard let image else {
                present(Strings.t("errorUnknown", language: language))
                return
            }
            resultImage = image
            try await PortraitDelivery.save(image)
            savedNotice = Strings.t("photoSaved", language: language)
        } catch {
            present(error.localizedDescription)
        }
    }

    private func fetchImage() async throws -> UIImage? {
        guard let resultURL else { return nil }
        let (data, response) = try await URLSession.shared.data(from: resultURL)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
        return UIImage(data: data)
    }

    private func deliver(_ url: URL, language: AppLanguage) async {
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode),
                  let image = UIImage(data: data) else {
                present(Strings.t("errorUnknown", language: language))
                return
            }
            resultImage = image
            if let data = image.jpegData(compressionQuality: 0.9) {
                try? data.write(to: Self.resultFile, options: .atomic)
            }
            try await PortraitDelivery.save(image)
            savedNotice = Strings.t("photoSaved", language: language)
            await PortraitDelivery.notify(
                title: Strings.t("photoNotifyTitle", language: language),
                body: Strings.t("photoNotifyBody", language: language)
            )
        } catch {
            if Self.isCancellation(error) { return }
            present(error.localizedDescription)
        }
    }

    private static func isCancellation(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        let urlError = error as? URLError
        return urlError?.code == .cancelled
    }

    private func present(_ message: String) {
        alertMessage = message
        isAlertPresented = true
    }

    private func client(language: AppLanguage, initData: String) -> APIClient {
        APIClient(initData: initData, languageCode: language.rawValue)
    }

    private static let jobKey = "batyr_job_id"
    private static let resultKey = "batyr_result_url"

    private static var previewFile: URL {
        supportFile("batyr-preview.jpg")
    }

    private static var resultFile: URL {
        supportFile("batyr-result.jpg")
    }

    private static func supportFile(_ name: String) -> URL {
        let directory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent(name)
    }

    private static func jpegData(from data: Data) -> Data {
        guard let image = UIImage(data: data) else { return data }
        let maxSide: CGFloat = 1600
        let largest = max(image.size.width, image.size.height)
        let rendered: UIImage
        if largest > maxSide {
            let ratio = maxSide / largest
            let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
            let renderer = UIGraphicsImageRenderer(size: size)
            rendered = renderer.image { _ in
                image.draw(in: CGRect(origin: .zero, size: size))
            }
        } else {
            rendered = image
        }
        return rendered.jpegData(compressionQuality: 0.85) ?? data
    }
}
