import Foundation

enum AudioFileAnalysisError: LocalizedError {
    case invalidFile

    var errorDescription: String? {
        "The selected audio file could not be analyzed."
    }
}

enum SoundClassificationError: LocalizedError {
    case requestCreationFailed
    case analysisFailed
    case noResults
    case unsupported

    var errorDescription: String? {
        switch self {
        case .requestCreationFailed:
            return "Unable to start sound classification."
        case .analysisFailed:
            return "Sound analysis failed."
        case .noResults:
            return "No sound classification results were produced."
        case .unsupported:
            return "Sound classification is not available on this device."
        }
    }
}

enum SpeechRecognitionError: LocalizedError {
    case permissionDenied
    case recognizerUnavailable
    case onDeviceNotSupported
    case transcriptionFailed
    case emptyResult

    var errorDescription: String? {
        switch self {
        case .permissionDenied:
            return "Speech recognition permission is required."
        case .recognizerUnavailable:
            return "Speech recognizer is unavailable."
        case .onDeviceNotSupported:
            return "On-device speech recognition is not supported."
        case .transcriptionFailed:
            return "Unable to transcribe audio."
        case .emptyResult:
            return "No transcription was produced."
        }
    }
}
