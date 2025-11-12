//
//  VisionTranslationView.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import PhotosUI
import SwiftUI
import Translation
import _Translation_SwiftUI

struct VisionTranslationView: View {
    @StateObject private var viewModel: VisionTranslationViewModel
    @State private var selectedItem: PhotosPickerItem?
    @State private var isCameraPresented = false

    init(viewModel: VisionTranslationViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [.indigo.opacity(0.35), .purple.opacity(0.25)],
                           startPoint: .topLeading,
                           endPoint: .bottomTrailing)
                .blur(radius: 60)
                .overlay(.ultraThinMaterial)
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    sessionStatus
                    imagePreview
                    pickerActions
                    translationResults
                    metricsCard

                    if let notice = viewModel.state.offlineNotice {
                        Label(notice, systemImage: "bolt.horizontal.circle")
                            .font(.footnote)
                            .foregroundStyle(.yellow)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let error = viewModel.state.errorMessage {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)
                    }
                }
                .padding(30)
            }
            .scrollIndicators(.hidden)
        }
        .sheet(isPresented: $isCameraPresented) {
            CameraView(
                selectedImage: viewModel.binding(\.selectedImage),
                onCapture: { image in
                    viewModel.handleCapturedImage(image)
                }
            )
        }
        .translationTask(source: nil, target: Locale.Language(identifier: "en")) { session in
            await MainActor.run {
                viewModel.registerTranslationSession(TranslationSessionAdapter(session: session))
            }
        }
        .onChange(of: selectedItem) { _, newValue in
            guard let item = newValue else { return }
            Task {
                await viewModel.processPickedItem(item)
            }
            selectedItem = nil
        }
    }

    private var sessionStatus: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Unified Vision → Text → Translation", systemImage: "text.viewfinder")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
                if viewModel.state.isProcessing {
                    ProgressView()
                        .tint(.secondary)
                }
            }

            if viewModel.state.detectedLanguageDescription.isEmpty == false {
                Text(viewModel.state.detectedLanguageDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if viewModel.state.isSessionReady == false {
                Text("Preparing on-device translation. This happens only once.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Select or capture an image to start the pipeline.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if viewModel.state.translationModeDescription.isEmpty == false {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mode: \(viewModel.state.translationModeDescription)")
                        .font(.footnote)
                        .foregroundStyle(.primary)
                    Text(viewModel.state.translationModeDetail)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .overlay(
            RoundedRectangle(cornerRadius: 28)
                .stroke(.white.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: .white.opacity(0.18), radius: 18, y: 6)
    }

    private var imagePreview: some View {
        Group {
            if let image = viewModel.state.selectedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 260)
                    .clipShape(RoundedRectangle(cornerRadius: 25))
                    .shadow(color: .white.opacity(0.15), radius: 12, y: 5)
                    .overlay(
                        RoundedRectangle(cornerRadius: 25)
                            .strokeBorder(.white.opacity(0.25), lineWidth: 1)
                    )
                    .overlay {
                        if viewModel.state.isProcessing {
                            ProgressView()
                                .tint(.white)
                                .padding()
                                .background(.thinMaterial, in: Circle())
                        }
                    }
            } else {
                RoundedRectangle(cornerRadius: 25)
                    .fill(.ultraThinMaterial)
                    .frame(height: 260)
                    .overlay(Text("No image selected").foregroundStyle(.secondary))
                    .shadow(color: .white.opacity(0.1), radius: 8)
            }
        }
    }

    private var translationResults: some View {
        VStack(spacing: 18) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Detected Text")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                if viewModel.state.recognizedText.isEmpty {
                    Text("Detected text will appear here after scanning.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text(viewModel.state.recognizedText)
                        .font(.body)
                        .foregroundStyle(.primary)
                }
            }

            Divider().opacity(0.3)

            VStack(alignment: .leading, spacing: 8) {
                Text("Translated Text")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                if viewModel.state.translatedText.isEmpty {
                    Text("Translation will appear once the pipeline completes.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Text(viewModel.state.translatedText)
                        .font(.body.bold())
                        .foregroundStyle(
                            LinearGradient(colors: [.mint, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .shadow(color: .white.opacity(0.2), radius: 20, y: 8)
    }

    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pipeline Timing")
                .font(.headline)
                .foregroundStyle(.secondary)

            HStack(spacing: 16) {
                metricView(title: "Detection", value: viewModel.state.metrics.formatted(viewModel.state.metrics.detection))
                metricView(title: "Translation", value: viewModel.state.metrics.formatted(viewModel.state.metrics.translation))
                metricView(title: "Total", value: viewModel.state.metrics.formatted(viewModel.state.metrics.total))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 30))
        .shadow(color: .white.opacity(0.2), radius: 20, y: 8)
    }

    private func metricView(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var pickerActions: some View {
        VStack(spacing: 12) {
            PhotosPicker(selection: $selectedItem, matching: .images) {
                Label("Choose Photo", systemImage: "photo.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(colors: [.white.opacity(0.25), .white.opacity(0.05)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                    )
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(LinearGradient(colors: [.white.opacity(0.4), .clear],
                                                   startPoint: .topLeading,
                                                   endPoint: .bottomTrailing),
                                    lineWidth: 1)
                    )
                    .shadow(color: .white.opacity(0.2), radius: 10, y: 4)
            }

            Button {
                isCameraPresented = true
            } label: {
                Label("Capture Photo", systemImage: "camera.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(colors: [.white.opacity(0.25), .white.opacity(0.05)],
                                       startPoint: .topLeading,
                                       endPoint: .bottomTrailing)
                    )
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(LinearGradient(colors: [.white.opacity(0.4), .clear],
                                                   startPoint: .topLeading,
                                                   endPoint: .bottomTrailing),
                                    lineWidth: 1)
                    )
                    .shadow(color: .white.opacity(0.2), radius: 10, y: 4)
            }
            .buttonStyle(.plain)
        }
    }
}
