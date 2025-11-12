//
//  SpeechRecognitionService.swift
//  LiquidVision
//
//  Created by Yassine Lamtalaa on 11/24/25.
//

import AVFAudio
import AVFoundation
import Speech

protocol SpeechRecognitionServicing {
    func ensureSpeechAuthorization() async throws
    func ensurePermissions() async throws
    func transcribeFile(at url: URL) async throws -> String
    nonisolated func makeRecognizer() throws -> SFSpeechRecognizer
}

final class SpeechRecognitionService: SpeechRecognitionServicing {
    private let audioSession: AVAudioSession

    init(audioSession: AVAudioSession = .sharedInstance()) {
        self.audioSession = audioSession
    }

    func ensureSpeechAuthorization() async throws {
        let status = await requestSpeechAuthorization()
        guard status == .authorized else { throw SpeechRecognitionError.permissionDenied }
    }

    func ensurePermissions() async throws {
        try await ensureSpeechAuthorization()
        let microphoneGranted = await requestMicrophonePermission()
        guard microphoneGranted else { throw SpeechRecognitionError.permissionDenied }
    }

    func transcribeFile(at url: URL) async throws -> String {
        let recognizer = try makeRecognizer()
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false

        return try await withCheckedThrowingContinuation { continuation in
            let taskHolder = SpeechRecognitionTaskHolder()
            taskHolder.task = recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    taskHolder.invalidate()
                    continuation.resume(throwing: error)
                    return
                }

                guard let result else { return }

                if result.isFinal {
                    let transcription = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                    if transcription.isEmpty {
                        taskHolder.invalidate()
                        continuation.resume(throwing: SpeechRecognitionError.emptyResult)
                    } else {
                        taskHolder.invalidate()
                        continuation.resume(returning: transcription)
                    }
                }
            }

            guard taskHolder.task != nil else {
                continuation.resume(throwing: SpeechRecognitionError.transcriptionFailed)
                return
            }
        }
    }

    func makeRecognizer() throws -> SFSpeechRecognizer {
        guard let recognizer = SFSpeechRecognizer() else {
            throw SpeechRecognitionError.recognizerUnavailable
        }

        if recognizer.supportsOnDeviceRecognition == false {
            throw SpeechRecognitionError.onDeviceNotSupported
        }

        return recognizer
    }

    private func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func requestMicrophonePermission() async -> Bool {
        if #available(iOS 17.0, *) {
            return await withCheckedContinuation { continuation in
                AVAudioApplication.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        } else {
            return await withCheckedContinuation { continuation in
                audioSession.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        }
    }
}

private final class SpeechRecognitionTaskHolder {
    var task: SFSpeechRecognitionTask?

    func invalidate() {
        task = nil
    }
}
