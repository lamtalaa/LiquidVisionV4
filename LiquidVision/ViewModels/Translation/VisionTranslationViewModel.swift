//
//  VisionTranslationViewModel.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import Foundation
import PhotosUI
import SwiftUI
import Translation
import UIKit

struct VisionTranslationViewState {
    struct Metrics: Equatable {
        var detection: TimeInterval = 0
        var translation: TimeInterval = 0
        var total: TimeInterval = 0

        func formatted(_ value: TimeInterval) -> String {
            String(format: "%.2fs", value)
        }
    }

    var selectedImage: UIImage?
    var recognizedText: String = ""
    var translatedText: String = ""
    var detectedLanguageDescription: String = ""
    var translationModeDescription: String = ""
    var translationModeDetail: String = ""
    var metrics = Metrics()
    var isProcessing = false
    var errorMessage: String?
    var offlineNotice: String?
    var isSessionReady = false
}

enum VisionTranslationError: LocalizedError {
    case noTextDetected
    case missingSession

    var errorDescription: String? {
        switch self {
        case .noTextDetected:
            return "No readable text detected. Try a clearer photo."
        case .missingSession:
            return "Translation engine is still preparing. Please try again in a moment."
        }
    }
}

@MainActor
final class VisionTranslationViewModel: ObservableObject {
    @Published private(set) var state = VisionTranslationViewState()

    private let textRecognizer: TextRecognitionServicing
    private let languageDetector: LanguageDetectionServicing
    private let translationService: TextTranslationServicing
    private let clock: () -> Date
    private var translationSession: TranslationSessioning?

    init(
        textRecognizer: TextRecognitionServicing = TextRecognitionService(),
        languageDetector: LanguageDetectionServicing = LanguageDetectionService(),
        translationService: TextTranslationServicing = TextTranslationService(),
        clock: @escaping () -> Date = Date.init
    ) {
        self.textRecognizer = textRecognizer
        self.languageDetector = languageDetector
        self.translationService = translationService
        self.clock = clock
    }

    func binding<Value>(_ keyPath: WritableKeyPath<VisionTranslationViewState, Value>) -> Binding<Value> {
        Binding(
            get: { self.state[keyPath: keyPath] },
            set: { self.state[keyPath: keyPath] = $0 }
        )
    }

    func processPickedItem(_ item: PhotosPickerItem?) async {
        guard let item else { return }

        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                state.errorMessage = "Unable to load image from your library."
                return
            }

            await startPipeline(with: image)
        } catch {
            state.errorMessage = error.localizedDescription
        }
    }

    func handleCapturedImage(_ image: UIImage) {
        Task {
            await startPipeline(with: image)
        }
    }

    func registerTranslationSession(_ session: TranslationSessioning) {
        translationSession = session
        state.isSessionReady = true
    }

    func startPipeline(with image: UIImage) async {
        await runPipeline(with: image)
    }

    private func runPipeline(with image: UIImage) async {
        guard let session = translationSession else {
            state.errorMessage = VisionTranslationError.missingSession.errorDescription
            return
        }

        state.selectedImage = image
        state.isProcessing = true
        state.errorMessage = nil
        state.offlineNotice = nil
        state.metrics = .init()

        let pipelineStart = clock()

        do {
            let detectionStart = clock()
            let result = try await textRecognizer.recognizeText(in: image)
            let detectionDuration = clock().timeIntervalSince(detectionStart)

            let recognizedText = result.fullText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard recognizedText.isEmpty == false else {
                throw VisionTranslationError.noTextDetected
            }

            let detectedLanguage = languageDetector.detectLanguage(for: recognizedText)

            state.recognizedText = recognizedText
            state.translatedText = ""
            state.detectedLanguageDescription = detectionOnlyDescription(for: detectedLanguage)
            state.translationModeDescription = ""
            state.translationModeDetail = ""

            let translationStart = clock()
            let translation = try await translationService.translate(
                text: recognizedText,
                using: session,
                detectedLanguage: detectedLanguage?.localeLanguage
            )
            let translationDuration = clock().timeIntervalSince(translationStart)
            let totalDuration = clock().timeIntervalSince(pipelineStart)

            state.recognizedText = recognizedText
            state.translatedText = translation.translatedText
            state.detectedLanguageDescription = languageDescription(
                detectedLanguage: detectedLanguage,
                fallback: translation.detectedLanguage
            )
            state.translationModeDescription = translation.mode.displayName
            state.translationModeDetail = translation.mode.detail
            state.metrics = .init(
                detection: detectionDuration,
                translation: translationDuration,
                total: totalDuration
            )
            state.offlineNotice = translation.mode == .onlineFallback ? translation.mode.detail : nil
            state.isProcessing = false
        } catch {
            state.isProcessing = false
            state.translationModeDescription = ""
            state.translationModeDetail = ""
            state.translatedText = ""
            state.detectedLanguageDescription = ""
            state.offlineNotice = nil

            if let visionError = error as? VisionTranslationError {
                state.errorMessage = visionError.errorDescription
            } else if let recognitionError = error as? TextRecognitionError {
                state.errorMessage = recognitionError.errorDescription
            } else if let translationError = error as? TextTranslationError {
                state.errorMessage = translationError.errorDescription
            } else {
                state.errorMessage = error.localizedDescription
            }
        }
    }

    private func languageDescription(
        detectedLanguage: LanguageDetectionResult?,
        fallback: Locale.Language
    ) -> String {
        var detectedComponents: [String] = []
        if let detectedLanguage {
            let locale = Locale(identifier: detectedLanguage.language.rawValue)
            let name = locale.localizedString(forIdentifier: detectedLanguage.language.rawValue) ?? detectedLanguage.language.rawValue
            let confidence = Int((detectedLanguage.confidence * 100).rounded())
            detectedComponents.append("\(name) (~\(confidence)% confidence)")
        } else {
            let fallbackIdentifier = localeIdentifier(for: fallback)
            let locale = Locale(identifier: fallbackIdentifier)
            let name = locale.localizedString(forIdentifier: fallbackIdentifier) ?? fallbackIdentifier
            detectedComponents.append(name)
        }

        let targetIdentifier = "en"
        let targetLocale = Locale(identifier: targetIdentifier)
        let targetName = targetLocale.localizedString(forIdentifier: targetIdentifier) ?? "English"
        return detectedComponents.joined(separator: " → ") + " → \(targetName)"
    }

    private func detectionOnlyDescription(for detection: LanguageDetectionResult?) -> String {
        guard let detection else { return "" }
        let locale = Locale(identifier: detection.language.rawValue)
        let name = locale.localizedString(forIdentifier: detection.language.rawValue) ?? detection.language.rawValue
        let confidence = Int((detection.confidence * 100).rounded())
        return "Detected: \(name) (~\(confidence)% confidence)"
    }

    private func localeIdentifier(for language: Locale.Language) -> String {
        if let code = language.languageCode?.identifier {
            return code
        }
        return "und"
    }
}
