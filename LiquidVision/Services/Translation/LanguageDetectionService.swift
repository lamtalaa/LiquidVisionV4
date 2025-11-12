//
//  LanguageDetectionService.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import Foundation
import NaturalLanguage

protocol LanguageDetectionServicing {
    func detectLanguage(for text: String) -> LanguageDetectionResult?
}

struct LanguageDetectionService: LanguageDetectionServicing {
    func detectLanguage(for text: String) -> LanguageDetectionResult? {
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)

        guard let language = recognizer.dominantLanguage else {
            return nil
        }

        let hypotheses = recognizer.languageHypotheses(withMaximum: 1)
        let score = hypotheses[language] ?? 0
        return LanguageDetectionResult(language: language, confidence: score)
    }
}
