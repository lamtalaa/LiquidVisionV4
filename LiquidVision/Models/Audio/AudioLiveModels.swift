import Foundation

struct LiveAudioHandlers {
    let onTranscription: @Sendable (String) -> Void
    let onClassifications: @Sendable ([AudioClassificationResult]) -> Void
    let onError: @Sendable (Error) -> Void
    let onCompletion: @Sendable (String, [AudioClassificationResult]) -> Void
}
