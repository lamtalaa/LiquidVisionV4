import Foundation

struct SentimentAnalysisResult: Equatable {
    let score: Double
    let sentiment: SentimentPolarity
}

enum SentimentPolarity: String, Equatable {
    case negative
    case neutral
    case positive

    init(score: Double) {
        switch score {
        case ..<0:
            self = .negative
        case 0:
            self = .neutral
        default:
            self = .positive
        }
    }

    var displayName: String {
        rawValue.capitalized
    }
}

enum SentimentAnalysisError: LocalizedError {
    case emptyText
    case noScore
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .emptyText:
            return "Please enter some text to analyze."
        case .noScore:
            return "Unable to evaluate sentiment for the provided text."
        case .underlying(let error):
            return error.localizedDescription
        }
    }
}
