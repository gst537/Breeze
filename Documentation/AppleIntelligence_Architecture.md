# Apple Intelligence Architecture & Integration Reference

> **Context**: This document preserves the full architecture and technical design of the Apple Intelligence (`SystemLanguageModel` / `FoundationModels`) integration previously in Breeze (inherited from Kaset). It serves as the reference implementation should we reintroduce local on-device intelligence as a future capability once Apple's on-device models are mature, pre-installed, and broadly supported across macOS versions.

---

## 1. System Requirements & FoundationModels Framework

- **Target Framework**: `FoundationModels` (Apple private/pre-release framework on macOS 15.2+ / macOS 26)
- **Model Type**: `SystemLanguageModel` (Apple on-device 3B parameter model running on Apple Silicon Neural Engine)
- **Zero Cloud Latency**: All inferences run locally without network requests, API keys, or cloud costs.

### Availability Checks
```swift
import FoundationModels

// Availability states:
switch SystemLanguageModel.default.availability {
case .available:
    // Model is loaded and ready
case .unavailable(.modelNotReady):
    // Model is downloading or not yet enabled in System Settings
case .unavailable(.deviceNotSupported):
    // Hardware lacks Apple Silicon Neural Engine requirements
case .unavailable(.localeNotSupported):
    // Apple Intelligence restricted in current region/locale
@unknown default:
    break
}
```

---

## 2. Session Architecture

### Command Parsing Session (Natural Language Music Control)
Used for parsing user queries like *"play upbeat workout music"* into structured commands:
```swift
let configuration = SystemLanguageModel.SessionConfiguration(
    instructions: """
    You are Breeze's music assistant. Parse user requests into structured tool calls.
    Available actions: Search, Play, QueueNext, AddToQueue, CreatePlaylist.
    """,
    temperature: 0.1 // Low temperature for deterministic schema adherence
)
let session = SystemLanguageModel.default.createSession(configuration: configuration)
```

### Guided / Structured Generation
Instead of free-form text, responses are constrained to a Swift type conforming to `@Generatable`:
```swift
@Generatable
struct CommandBarParseResult {
    @Field(description: "Primary search or playback query")
    var query: String
    
    @Field(description: "Target action to execute")
    var action: MusicAction
    
    @Field(description: "Mood or genre filter if specified")
    var genre: String?
}

let result = try await session.respond(to: prompt, generating: CommandBarParseResult.self)
```

---

## 3. Lyrics Analysis & Song Insights (Liner Notes)

Used for generating artistic backstories and themes from song lyrics:
```swift
@Generatable
struct LyricsSummary {
    @Field(description: "Dominant emotional mood of the song (e.g. Melancholic, Euphoric, Reflective)")
    var mood: String
    
    @Field(description: "3 to 4 core themes explored in the lyrics")
    var themes: [String]
    
    @Field(description: "A 2-sentence summary of the song's narrative or meaning")
    var explanation: String
}
```

Streaming generation is supported using `session.respondStream(to: prompt)` to stream themes and partial summaries as tokens arrive.

---

## 4. Why It Failed on macOS (Root Cause)

1. **Model Download Gated**: macOS requires the user to opt-in to Apple Intelligence in `System Settings -> Apple Intelligence & Siri`, and wait for the multi-gigabyte model assets to download in the background.
2. **State `.modelNotReady`**: Until the model is completely verified and resident, any prompt request throws `.unavailable(.modelNotReady)` or `GenerationError`.
3. **Slop UI Tells**: Surfacing generic AI sparkle ✨ buttons and unhandled error banners (`"Retry"`) creates a broken user experience when the local model is asleep or missing.

---

## 5. Blueprint for Future Reintroduction

When re-implementing in Breeze:
1. **Never Show Sparkles (✨)**: Use musical metaphors: `"Liner Notes"`, `"Natural Search"`, or `"Music Insights"`.
2. **Silent Availability**: Do not render buttons or tabs if `SystemLanguageModel.default.availability != .available`. If the model is not ready, the UI remains 100% clean with zero placeholders or retry errors.
3. **Hybrid Fallback**: When Apple Intelligence is absent, support an optional BYOK (Bring Your Own Key) Google Gemini API or local Ollama endpoint.

