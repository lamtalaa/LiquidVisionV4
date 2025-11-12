//
//  TextRecognitionService.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import Foundation
@preconcurrency import Vision
import UIKit

protocol TextRecognitionServicing {
    func recognizeText(in image: UIImage) async throws -> TextRecognitionResult
}

struct TextRecognitionService: TextRecognitionServicing {
    func recognizeText(in image: UIImage) async throws -> TextRecognitionResult {
        guard let cgImage = image.cgImage else {
            throw TextRecognitionError.invalidImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: TextRecognitionError.underlying(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation],
                      observations.isEmpty == false else {
                    continuation.resume(throwing: TextRecognitionError.noTextFound)
                    return
                }

                let segments = observations.compactMap { observation -> TextRecognitionResult.Segment? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return TextRecognitionResult.Segment(
                        text: candidate.string,
                        confidence: Double(candidate.confidence)
                    )
                }

                guard segments.isEmpty == false else {
                    continuation.resume(throwing: TextRecognitionError.noTextFound)
                    return
                }

                continuation.resume(returning: TextRecognitionResult(segments: segments))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = true
            request.minimumTextHeight = 0.02

            let orientation = CGImagePropertyOrientation(image.imageOrientation)
            let handler = VNImageRequestHandler(cgImage: cgImage, orientation: orientation)

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    continuation.resume(throwing: TextRecognitionError.underlying(error))
                }
            }
        }
    }
}

private extension CGImagePropertyOrientation {
    init(_ orientation: UIImage.Orientation) {
        switch orientation {
        case .up: self = .up
        case .down: self = .down
        case .left: self = .left
        case .right: self = .right
        case .upMirrored: self = .upMirrored
        case .downMirrored: self = .downMirrored
        case .leftMirrored: self = .leftMirrored
        case .rightMirrored: self = .rightMirrored
        @unknown default: self = .up
        }
    }
}
