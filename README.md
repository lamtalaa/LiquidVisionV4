# LiquidVision

## Overview
LiquidVision is an iOS showcase of on-device intelligence built with SwiftUI. It combines real-time computer vision, Natural Language sentiment analysis, ambient audio classification, and a unified capture → OCR → translation workflow. The experience is organized into dedicated tabs with lightweight coordinators so that navigation and dependency wiring stay clean while each feature follows MVVM conventions.

## Tech Stack
- **Language**: Swift 5.10
- **UI**: SwiftUI, PhotosUI
- **ML / AI**: Core ML (MobileNetV2), Vision, SoundAnalysis, Translation, NaturalLanguage (NLTagger, NLLanguageRecognizer)
- **Audio**: AVFoundation, AVFAudio, Speech framework (on-device recognition)
- **Asynchrony**: Structured Concurrency (async/await), actors
- **Persistence**: JSON logging via `FileManager`
- **Tooling**: Xcode 16.4+, XCTest

## Architecture
LiquidVision follows MVVM with a Coordinator layer:
- **Models** – Plain value types describing domain data (classification results, audio log entries, translation responses, errors).
- **Services** – Protocol-driven workers that wrap system frameworks (e.g., `ImageClassificationServicing`, `SpeechRecognitionServicing`). They depend on models but never on UI.
- **ViewModels** – ObservableObjects exposing immutable state structs; they orchestrate async work by calling services.
- **Views** – SwiftUI renderers that bind to view models, own presentation (sheets, pickers), and stay declarative.
- **Coordinators** – Resolve dependencies and hand fully-built view models to SwiftUI tabs. `AppCoordinator` caches singletons while feature coordinators stay lightweight.

This structure keeps side effects isolated, makes unit testing straightforward, and mirrors how the tab-based UX is composed.

## Project Structure
```
LiquidVision/
├── LiquidVisionApp.swift
├── Assets.xcassets /
├── MobileNetV2.mlmodel
├── Views/
│   ├── Vision/ClassificationView.swift
│   ├── Sentiment/SentimentView.swift
│   ├── Audio/AudioAnalyzerView.swift
│   ├── Translation/VisionTranslationView.swift
│   └── Shared/{LiquidVisionRootView.swift, CameraView.swift, ...}
├── ViewModels/
│   ├── Vision/ClassificationViewModel.swift
│   ├── Sentiment/SentimentViewModel.swift
│   ├── Audio/AudioAnalyzerViewModel.swift
│   └── Translation/VisionTranslationViewModel.swift
├── Models/
│   ├── Vision/ClassificationModels.swift
│   ├── Sentiment/SentimentModels.swift
│   ├── Audio/{AudioAnalysisModels.swift, AudioErrorModels.swift, AudioLiveModels.swift}
│   └── Translation/{TextTranslationModels.swift, TextRecognitionModels.swift, LanguageDetectionModels.swift}
├── Services/
│   ├── Vision/{ImageClassificationService.swift, MobileNetImageClassifier.swift}
│   ├── Sentiment/SentimentAnalysisService.swift
│   ├── Audio/{AudioAnalysisLogger.swift, AudioFileAnalyzer.swift, LiveAudioAnalyzer.swift,
│   │          SoundClassificationService.swift, SpeechRecognitionService.swift}
│   └── Translation/{TextTranslationService.swift, TextRecognitionService.swift,
│                    LanguageDetectionService.swift, TranslationSessionAdapter.swift}
├── Coordinators/
│   ├── App/{AppCoordinator.swift, CoordinatorRegistry.swift}
│   ├── Vision/ClassificationCoordinator.swift
│   ├── Sentiment/SentimentCoordinator.swift
│   ├── Audio/AudioAnalyzerCoordinator.swift
│   └── Translation/VisionTranslationCoordinator.swift
└── Tests/
    ├── LiquidVisionTests/... (unit tests)
    └── LiquidVisionUITests/... (UI smoke tests)
```

## Features
1. **Vision Tab** – Pick or capture an image, run MobileNetV2 through Vision, show the top prediction with confidence, and immediately analyze the predicted label’s sentiment.
2. **Sentiment Tab** – Free-form text box that leverages NaturalLanguage sentiment scoring with friendly status messaging and loading state.
3. **Audio Tab** – Import audio files or stream from the mic, producing simultaneous speech transcripts and top ambient classifications using Speech + SoundAnalysis. Every session is recorded to `analysis_log.json` for auditing.
4. **Translate Tab** – Unified image → OCR → language detection → translation pipeline using Vision text recognition, `NLLanguageRecognizer`, and the on-device Translation framework (with offline preparation + fallback metrics). Timing data is surfaced for each stage and both detected + translated text are shown together.
5. **Camera & Media Utilities** – Reusable `CameraView` wrapper plus PhotosPicker integration ensure the same UX across tabs.

## Example Usage
1. **Image Classification**
   - Launch the app (default Vision tab).
   - Tap “Choose Photo” or “Capture Photo”; once processed, review prediction, confidence, and derived sentiment.
2. **Sentiment Analysis**
   - Switch to Sentiment tab, type text, tap “Analyze Sentiment”. The keyboard dismisses automatically and results show beneath the editor.
3. **Audio Lab**
   - In Audio tab, tap “Import Audio” to analyze a file or “Start Live Session” to stream the microphone. Watch transcription/classification update live; logs are appended to Documents/`analysis_log.json`.
4. **Translation Pipeline**
   - Open Translate tab, supply or capture an image containing text. The screen displays detected language, translation mode (offline/prepared/fallback), both texts, and per-stage timing. Offline packs auto-prepare when possible.

## Testing
Unit and async integration coverage lives under `LiquidVisionTests`. Run everything via:
```bash
xcodebuild test \
  -scheme LiquidVision \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro' \
  -enableCodeCoverage YES
```
Key suites include:
- `ClassificationViewModelTests`, `SentimentViewModelTests`, `AudioAnalyzerViewModelTests`
- `AudioAnalysisLoggerTests`, `VisionTranslationViewModelTests`

UI smoke tests reside in `LiquidVisionUITests` for basic navigation flows. After running tests, inspect Xcode’s coverage report to ensure total coverage remains ≥ 60%. EOF
