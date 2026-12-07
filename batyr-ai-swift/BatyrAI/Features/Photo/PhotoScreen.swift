import PhotosUI
import SwiftUI
import UIKit

struct PhotoScreen: View {
    @Bindable var model: PhotoModel
    @Environment(AppSettings.self) private var settings
    @State private var genderOpen = false
    @State private var showSources = false
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        ZStack {
            Image("bg-photo")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
            Color.black.opacity(0.5).ignoresSafeArea()

            GeometryReader { proxy in
                let imageSide = min(220, max(120, proxy.size.height * 0.34))
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Text(Strings.t("beBatyr", language: settings.language))
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(BatyrPalette.titleGold)
                            .shadow(color: .black.opacity(0.9), radius: 2, y: 2)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                        PhotoTooltip(text: Strings.t("photoTooltip", language: settings.language))
                    }
                    .zIndex(99)

                    if model.step == .upload {
                        uploadStep(imageSide: imageSide)
                    } else {
                        resultStep(imageSide: imageSide)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 36)
                .padding(.bottom, 12)
                .frame(width: proxy.size.width, height: proxy.size.height, alignment: .center)
            }
        }
        .alert(model.alertMessage, isPresented: $model.isAlertPresented) {
            Button("OK", role: .cancel) {}
        }
        .confirmationDialog(Strings.t("uploadLabel", language: settings.language), isPresented: $showSources, titleVisibility: .visible) {
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button(Strings.t("uploadCamera", language: settings.language)) {
                    showCamera = true
                }
            }
            Button(Strings.t("uploadLibrary", language: settings.language)) {
                showLibrary = true
            }
            Button(Strings.t("clear", language: settings.language), role: .cancel) {}
        }
        .photosPicker(isPresented: $showLibrary, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadLibraryPhoto(item) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker { data in
                model.adopt(data)
            }
        }
        .task {
            model.resumeIfNeeded(language: settings.language, initData: settings.telegramInitData)
        }
    }

    private func uploadStep(imageSide: CGFloat) -> some View {
        VStack(spacing: 12) {
            if let preview = model.preview {
                Image(uiImage: preview)
                    .resizable()
                    .scaledToFill()
                    .frame(width: imageSide, height: imageSide)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(BatyrPalette.buttonGold, lineWidth: 2))
            } else {
                Button {
                    showSources = true
                } label: {
                    Image("upload-icon")
                        .resizable()
                        .scaledToFit()
                        .frame(width: imageSide, height: imageSide)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Strings.t("uploadLabel", language: settings.language))
            }

            VStack(spacing: 8) {
                Text(Strings.t("chooseBatyrType", language: settings.language))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color(white: 0.94))
                GenderMenu(
                    gender: $model.gender,
                    isOpen: $genderOpen,
                    language: settings.language,
                    isEnabled: model.preview == nil && !model.loading
                )
            }
            .zIndex(99)

            HStack(spacing: 16) {
                GoldButton(title: Strings.t("clear", language: settings.language), action: model.clear)
                GoldButton(
                    title: model.loading ? Strings.t("loading", language: settings.language) : Strings.t("becomeBatyr", language: settings.language),
                    isEnabled: model.photoData != nil && !model.loading,
                    action: generate
                )
            }
            .padding(.top, 8)
        }
    }

    private func resultStep(imageSide: CGFloat) -> some View {
        VStack(spacing: 12) {
            if model.loading {
                Text(model.loadingMessage.isEmpty ? Strings.t("generatingMessage", language: settings.language) : model.loadingMessage)
                    .font(.system(size: 16))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                ProgressView()
                    .tint(.white)
            } else if model.resultImage != nil || model.resultURL != nil {
                Text(Strings.t("photoReadyMessage", language: settings.language))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                resultPortrait(side: imageSide)
                if !model.savedNotice.isEmpty {
                    Text(model.savedNotice)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                }
            }

            if !model.loading, model.resultURL != nil || model.resultImage != nil {
                HStack(spacing: 12) {
                    GoldButton(title: Strings.t("downloadPhoto", language: settings.language), action: download)
                    GoldButton(title: Strings.t("uploadAnotherPhoto", language: settings.language), action: model.clear)
                }
                .padding(.top, 8)
            }
        }
    }

    @ViewBuilder
    private func resultPortrait(side: CGFloat) -> some View {
        if let resultImage = model.resultImage {
            Image(uiImage: resultImage)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: side, maxHeight: side)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        } else if let resultURL = model.resultURL {
            AsyncImage(url: resultURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFit()
                case .failure:
                    Text(Strings.t("errorUnknown", language: settings.language))
                        .foregroundStyle(.white)
                default:
                    ProgressView().tint(.white)
                }
            }
            .frame(maxWidth: side, maxHeight: side)
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }

    private func generate() {
        Task {
            await model.generate(language: settings.language, initData: settings.telegramInitData)
        }
    }

    private func download() {
        Task {
            await model.download(language: settings.language)
        }
    }

    private func loadLibraryPhoto(_ item: PhotosPickerItem) async {
        if let data = try? await item.loadTransferable(type: Data.self) {
            model.adopt(data)
        }
        pickerItem = nil
    }
}
