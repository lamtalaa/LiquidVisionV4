//
//  TextTranslationService.swift
//  LiquidVision
//
//  Created by Coding Assistant on 12/4/25.
//

import Foundation
import NaturalLanguage
import Translation

protocol TextTranslationServicing {
    func translate(
        text: String,
        using session: TranslationSessioning,
        detectedLanguage: Locale.Language?
    ) async throws -> TextTranslationResult
}

actor TextTranslationService: TextTranslationServicing {
    private let availability: LanguageAvailability
    private var preparedSessions: Set<ObjectIdentifier> = []
    private let defaultTarget = Locale.Language(identifier: "en")

    init(availability: LanguageAvailability = LanguageAvailability()) {
        self.availability = availability
    }

    func translate(
        text: String,
        using session: TranslationSessioning,
        detectedLanguage: Locale.Language?
    ) async throws -> TextTranslationResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            throw TextTranslationError.emptyText
        }

        let targetLanguage = session.targetLanguage ?? defaultTarget
        let status = try await availabilityStatus(for: trimmed, detectedLanguage: detectedLanguage, target: targetLanguage)

        if status == .unsupported {
            throw TextTranslationError.unsupportedLanguage
        }

        var mode: TranslationMode = status == .installed ? .offlineReady : .preparedOnDevice

        if needsPreparation(session: session, status: status) {
            do {
                try await session.prepareTranslation()
                preparedSessions.insert(ObjectIdentifier(session))
                mode = status == .installed ? .offlineReady : .preparedOnDevice
            } catch {
                preparedSessions.remove(ObjectIdentifier(session))
                mode = .onlineFallback
            }
        }

        do {
            let response = try await session.translate(trimmed)
            return TextTranslationResult(
                translatedText: response.targetText,
                detectedLanguage: response.sourceLanguage,
                mode: mode
            )
        } catch {
            throw TextTranslationError.translationFailed(error)
        }
    }

    private func availabilityStatus(
        for text: String,
        detectedLanguage: Locale.Language?,
        target: Locale.Language
    ) async throws -> LanguageAvailability.Status {
        if let detectedLanguage {
            return await availability.status(from: detectedLanguage, to: target)
        } else {
            return try await availability.status(for: text, to: target)
        }
    }

    private func needsPreparation(session: TranslationSessioning, status: LanguageAvailability.Status) -> Bool {
        guard session.sourceLanguage != nil else { return false }
        switch status {
        case .unsupported:
            return false
        case .installed, .supported:
            return preparedSessions.contains(ObjectIdentifier(session)) == false
        @unknown default:
            return false
        }
    }
}
