import Foundation
import NaturalLanguage

struct LanguageDetectionResult: Equatable {
    let language: NLLanguage
    let confidence: Double

    var localeLanguage: Locale.Language? {
        Locale.Language(identifier: language.rawValue)
    }
}
