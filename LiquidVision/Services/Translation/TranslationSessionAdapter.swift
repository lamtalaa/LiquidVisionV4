//
//  TranslationSessionAdapter.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import Foundation
import Translation

protocol TranslationSessioning: AnyObject {
    var sourceLanguage: Locale.Language? { get }
    var targetLanguage: Locale.Language? { get }
    func prepareTranslation() async throws
    func translate(_ string: String) async throws -> TranslationSession.Response
}

final class TranslationSessionAdapter: TranslationSessioning {
    private let session: TranslationSession

    init(session: TranslationSession) {
        self.session = session
    }

    var sourceLanguage: Locale.Language? { session.sourceLanguage }
    var targetLanguage: Locale.Language? { session.targetLanguage }

    func prepareTranslation() async throws {
        try await session.prepareTranslation()
    }

    func translate(_ string: String) async throws -> TranslationSession.Response {
        try await session.translate(string)
    }
}
