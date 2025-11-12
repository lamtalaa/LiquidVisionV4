import XCTest
@testable import LiquidVision
import NaturalLanguage
import Translation
import UIKit

@MainActor
final class VisionTranslationViewModelTests: XCTestCase {
    func testPipelineSuccessUpdatesState() async throws {
        let recognition = TextRecognitionResult(segments: [
            .init(text: "Hola", confidence: 0.9)
        ])
        let detection = LanguageDetectionResult(language: .spanish, confidence: 0.8)
        let translation = TextTranslationResult(
            translatedText: "Hello",
            detectedLanguage: Locale.Language(identifier: "es"),
            mode: .offlineReady
        )

        let recognitionService = MockTextRecognitionService(result: recognition)
        let detectionService = MockLanguageDetectionService(result: detection)
        let translationService = MockTextTranslationService(result: translation)
        let clock = TestClock(intervals: [0, 0.4, 0.0, 0.5, 0.0])

        let viewModel = VisionTranslationViewModel(
            textRecognizer: recognitionService,
            languageDetector: detectionService,
            translationService: translationService,
            clock: clock.tick
        )
        viewModel.registerTranslationSession(MockTranslationSession())

        await viewModel.startPipeline(with: TestImageFactory.makeImage())

        XCTAssertEqual(viewModel.state.recognizedText, "Hola")
        XCTAssertEqual(viewModel.state.translatedText, "Hello")
        XCTAssertEqual(viewModel.state.translationModeDescription, TranslationMode.offlineReady.displayName)
        XCTAssertEqual(viewModel.state.metrics.detection, 0.4, accuracy: 0.001)
        XCTAssertEqual(viewModel.state.metrics.translation, 0.5, accuracy: 0.001)
        XCTAssertEqual(viewModel.state.metrics.total, 0.9, accuracy: 0.001)
    }

    func testPipelineShowsErrorWhenNoText() async throws {
        let recognition = TextRecognitionResult(segments: [
            .init(text: "   \n", confidence: 0.1)
        ])

        let viewModel = VisionTranslationViewModel(
            textRecognizer: MockTextRecognitionService(result: recognition),
            languageDetector: MockLanguageDetectionService(result: nil),
            translationService: MockTextTranslationService(result: .init(
                translatedText: "",
                detectedLanguage: Locale.Language(identifier: "en"),
                mode: .offlineReady
            )),
            clock: { Date() }
        )
        viewModel.registerTranslationSession(MockTranslationSession())

        await viewModel.startPipeline(with: TestImageFactory.makeImage())

        XCTAssertEqual(viewModel.state.errorMessage, VisionTranslationError.noTextDetected.errorDescription)
        XCTAssertTrue(viewModel.state.translatedText.isEmpty)
    }
}

private struct MockTextRecognitionService: TextRecognitionServicing {
    let result: TextRecognitionResult
    func recognizeText(in image: UIImage) async throws -> TextRecognitionResult {
        result
    }
}

private struct MockLanguageDetectionService: LanguageDetectionServicing {
    let result: LanguageDetectionResult?
    func detectLanguage(for text: String) -> LanguageDetectionResult? { result }
}

private actor MockTextTranslationService: TextTranslationServicing {
    let result: TextTranslationResult

    init(result: TextTranslationResult) {
        self.result = result
    }

    func translate(text: String, using session: TranslationSessioning, detectedLanguage: Locale.Language?) async throws -> TextTranslationResult {
        result
    }
}

private final class MockTranslationSession: TranslationSessioning {
    var sourceLanguage: Locale.Language? = Locale.Language(identifier: "es")
    var targetLanguage: Locale.Language? = Locale.Language(identifier: "en")
    private(set) var prepared = false

    func prepareTranslation() async throws {
        prepared = true
    }

    func translate(_ string: String) async throws -> TranslationSession.Response {
        TranslationSession.Response(
            sourceLanguage: sourceLanguage ?? Locale.Language(identifier: "es"),
            targetLanguage: targetLanguage ?? Locale.Language(identifier: "en"),
            sourceText: string,
            targetText: "",
            clientIdentifier: nil
        )
    }
}

private final class TestClock {
    private let intervals: [TimeInterval]
    private var current: Date
    private var index = 0

    init(intervals: [TimeInterval]) {
        self.intervals = intervals
        self.current = Date()
    }

    func tick() -> Date {
        defer { advance() }
        return current
    }

    private func advance() {
        guard index < intervals.count else { return }
        current = current.addingTimeInterval(intervals[index])
        index += 1
    }
}
