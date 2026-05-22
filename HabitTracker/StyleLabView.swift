//
//  StyleLabView.swift
//  HabitTracker
//
//  Created by Codex on 5/22/26.
//

import CoreImage
import CoreImage.CIFilterBuiltins
import PhotosUI
import SwiftUI
import UIKit

struct StyleLabView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var selectedItem: PhotosPickerItem?
    @State private var sourceImage: UIImage?
    @State private var styledImage: UIImage?
    @State private var style: PhotoArtStyle = .pixel
    @State private var showingCamera = false

    private let renderer = PhotoStyleRenderer()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Style Lab")
                            .font(.largeTitle.weight(.bold))

                        Text("Turn a photo into a pixel avatar or a soft companion-style reference. Everything stays on this device.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)

                    Picker("Style", selection: $style) {
                        ForEach(PhotoArtStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    .onChange(of: style) { _, _ in
                        renderStyle()
                    }

                    PhotoPreviewCard(title: "Original", image: sourceImage, placeholder: "Choose or take a photo")
                        .padding(.horizontal)

                    PhotoPreviewCard(title: style.outputTitle, image: styledImage, placeholder: "Your styled preview appears here")
                        .padding(.horizontal)

                    VStack(spacing: 12) {
                        PhotosPicker(selection: $selectedItem, matching: .images) {
                            Label("Choose Photo", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)

                        Button {
                            showingCamera = true
                        } label: {
                            Label("Take Photo", systemImage: "camera")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .disabled(!UIImagePickerController.isSourceTypeAvailable(.camera))
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Style Lab")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
            .onChange(of: selectedItem) { _, newItem in
                Task { await loadPhoto(from: newItem) }
            }
            .sheet(isPresented: $showingCamera) {
                CameraPicker { image in
                    sourceImage = image
                    renderStyle()
                }
            }
        }
    }

    private func loadPhoto(from item: PhotosPickerItem?) async {
        guard let item,
              let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data)
        else { return }

        await MainActor.run {
            sourceImage = image
            renderStyle()
        }
    }

    private func renderStyle() {
        guard let sourceImage else {
            styledImage = nil
            return
        }

        styledImage = renderer.render(sourceImage, style: style)
    }
}

enum PhotoArtStyle: String, CaseIterable, Identifiable {
    case pixel
    case companion

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pixel: "Pixel"
        case .companion: "Pet Style"
        }
    }

    var outputTitle: String {
        switch self {
        case .pixel: "2D Pixel Art"
        case .companion: "Companion Style"
        }
    }
}

private struct PhotoPreviewCard: View {
    let title: String
    let image: UIImage?
    let placeholder: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)

            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(.secondarySystemGroupedBackground), Color(.systemBackground)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .padding(8)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "wand.and.stars")
                            .font(.title)
                        Text(placeholder)
                            .font(.subheadline)
                    }
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 220)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(minHeight: 240)
            .overlay {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(.white.opacity(0.55), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.05), radius: 14, y: 7)
        }
    }
}

private final class PhotoStyleRenderer {
    private let context = CIContext()

    func render(_ image: UIImage, style: PhotoArtStyle) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }

        let output: CIImage
        switch style {
        case .pixel:
            output = pixelImage(from: ciImage)
        case .companion:
            output = companionImage(from: ciImage)
        }

        guard let cgImage = context.createCGImage(output, from: output.extent) else { return image }
        return UIImage(cgImage: cgImage, scale: image.scale, orientation: image.imageOrientation)
    }

    private func pixelImage(from image: CIImage) -> CIImage {
        let pixelate = CIFilter.pixellate()
        pixelate.inputImage = image
        pixelate.scale = Float(max(10, min(image.extent.width, image.extent.height) / 44))

        let colorControls = CIFilter.colorControls()
        colorControls.inputImage = pixelate.outputImage
        colorControls.saturation = 1.35
        colorControls.contrast = 1.18
        colorControls.brightness = 0.02

        let posterize = CIFilter.colorPosterize()
        posterize.inputImage = colorControls.outputImage
        posterize.levels = 7

        return posterize.outputImage ?? image
    }

    private func companionImage(from image: CIImage) -> CIImage {
        let colorControls = CIFilter.colorControls()
        colorControls.inputImage = image
        colorControls.saturation = 1.28
        colorControls.contrast = 1.08
        colorControls.brightness = 0.04

        let bloom = CIFilter.bloom()
        bloom.inputImage = colorControls.outputImage
        bloom.intensity = 0.18
        bloom.radius = 4

        let posterize = CIFilter.colorPosterize()
        posterize.inputImage = bloom.outputImage
        posterize.levels = 18

        return posterize.outputImage ?? image
    }
}

private struct CameraPicker: UIViewControllerRepresentable {
    let completion: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(completion: completion, dismiss: dismiss)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let completion: (UIImage) -> Void
        let dismiss: DismissAction

        init(completion: @escaping (UIImage) -> Void, dismiss: DismissAction) {
            self.completion = completion
            self.dismiss = dismiss
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                completion(image)
            }
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}
