import Foundation
import Vision
import UIKit

struct TextRecognitionResult: Equatable {
    struct Segment: Equatable, Identifiable {
        let id = UUID()
        let text: String
        let confidence: Double
    }

    let segments: [Segment]

    var fullText: String {
        segments.map(\.text).joined(separator: "\n")
    }
}

enum TextRecognitionError: LocalizedError {
    case invalidImage
    case noTextFound
    case underlying(Error)

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            return "Unable to prepare the selected image for text recognition."
        case .noTextFound:
            return "No readable text was detected in the image."
        case .underlying(let error):
            return error.localizedDescription
        }
    }
}
