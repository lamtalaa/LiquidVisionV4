import Foundation

struct ClassificationResult: Equatable {
    let identifier: String
    let confidence: Double
}

enum ImageClassificationError: LocalizedError {
    case invalidImage
    case noResult
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "Unable to create CIImage."
        case .noResult:
            return "No prediction available."
        case .underlying(let error):
            return error.localizedDescription
        }
    }
}
