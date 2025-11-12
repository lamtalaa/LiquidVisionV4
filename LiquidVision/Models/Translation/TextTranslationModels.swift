import Foundation

struct TextTranslationResult: Equatable {
    let translatedText: String
    let detectedLanguage: Locale.Language
    let mode: TranslationMode
}

enum TranslationMode: Equatable {
    case offlineReady
    case preparedOnDevice
    case onlineFallback

    var displayName: String {
        switch self {
        case .offlineReady:
            return "Offline"
        case .preparedOnDevice:
            return "Prepared"
        case .onlineFallback:
            return "Online Fallback"
        }
    }

    var detail: String {
        switch self {
        case .offlineReady:
            return "Using previously installed on-device language packs."
        case .preparedOnDevice:
            return "Downloaded translation data for offline use during this run."
        case .onlineFallback:
            return "Falling back to online translation because offline data is unavailable."
        }
    }
}

enum TextTranslationError: LocalizedError {
    case emptyText
    case unsupportedLanguage
    case translationUnavailable
    case translationFailed(Error)

    var errorDescription: String? {
        switch self {
        case .emptyText:
            return "Please provide some text to translate."
        case .unsupportedLanguage:
            return "The detected language is not supported by on-device translation."
        case .translationUnavailable:
            return "Translation session has not been prepared yet."
        case .translationFailed(let error):
            return error.localizedDescription
        }
    }
}
