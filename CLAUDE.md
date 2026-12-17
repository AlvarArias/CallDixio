# CallDixio — CLAUDE.md

## Project Overview

Swift Package Library that wraps the [Lexin](http://lexin.nada.kth.se) dictionary API from KTH. Provides word lookup with translations, phonetics, inflections, and illustrations, primarily targeting Swedish–Spanish queries. Intended to be imported by iOS/macOS apps.

| Component | Type | Purpose |
|-----------|------|---------|
| `Sources/CallDixio/Data.swift` | Data models | Codable structs for Lexin JSON response |
| `Sources/CallDixio/LexinClient.swift` | Client | `Sendable` struct, calls the Lexin API with `async/await` |
| `Sources/CallDixio/WordViewModel.swift` | ViewModel | `@Observable` UI state on top of `LexinClient` |
| `Tests/CallDixioTests/` | Unit tests | XCTest suite for `WordViewModel` |

**Frameworks:** Foundation, Observation  
**Platforms:** iOS 26+, macOS 26+  
**Swift tools version:** 6.2  
**Swift language mode:** 6 (strict concurrency: complete)  
**External APIs:** Lexin API (KTH) — `https://lexin.nada.kth.se/lexin/service`

---

## Targets

| Target | Type | Purpose |
|--------|------|---------|
| `CallDixio` | Library | Main package target |
| `CallDixioTests` | Test | Unit tests for the library |

---

## Architecture

### Data Flow

```
View (host app)
  └── WordViewModel (results, error)
        └── LexinClient.search(word:direction:)
              └── URLSession.data(from:) → Lexin API
                    └── JSONDecoder → LexinResponse → [LexinEntry] → results
```

### Data Model (`Data.swift`)

| Struct | Role |
|--------|------|
| `LexinResponse` | Root response (internal) — `status`, `result: [LexinEntry]?` |
| `LexinEntry` | One dictionary entry — `value`, `type`, `variantID`, `baseLang`, `targetLang` |
| `BaseLang` | Source language data — `phonetic`, `inflection`, `meaning`, `explanation`, `comment`, `usage`, `graminfo`, `alternate`, `antonym`, `example`, `idiom`, `compound`, `derivation`, `reference`, `illustration` |
| `TargetLang` | Target language data — `translation`, `synonym`, `explanation`, `comment`, `example`, `idiom`, `compound`, `derivation` |
| `Phrase` / `RelatedWord` | Examples and idioms / compounds and derivations, linked across languages by `id` |
| `InflectionVariant` / `CrossReference` | Variant of an inflected form / pointer to another entry |
| `Phonetic` | Audio file path + phonetic transcription |
| `Inflection` | One inflected form of the word |
| `Illustration` | Image reference for the word |

All `CodingKeys` use `UpperCamelCase` to match the Lexin JSON schema.

### ViewModel (`WordViewModel.swift`)

`@Observable @MainActor final class WordViewModel` exposes:

```swift
var results: [LexinEntry] // populated after a successful fetch
var error: LexinError?   // nil on success, typed error on failure

init(client: LexinClient)
init(session: URLSession = .shared)               // injectable for testing
func fetchPosts(word: String, direction: LexinDirection) async  // triggers a Lexin API call
```

`LexinError` cases:

| Case | Causa |
|------|-------|
| `.invalidURL` | La URL construida no es válida |
| `.invalidResponse` | HTTP status != 200 |
| `.noMatch` | Sin coincidencias o palabra vacía |
| `.decodingFailed` | La respuesta no tiene el formato esperado |
| `.networkError(String)` | Error de red inesperado |

Call from views using `Task { }` or `.task { }`:
```swift
Button("Buscar") {
    Task { await viewModel.fetchPosts(word: word, direction: .swedishToSpanish) }
}
```

**`LexinDirection` values:**

| Case | API value | Meaning |
|------|-----------|---------|
| `.swedishToSpanish` | `to` | The word is Swedish |
| `.spanishToSwedish` | `from` | The word is Spanish |
| `.both` | `both` | Either language |

The `dir: String` methods are deprecated.

**API URL pattern:**
```
https://lexin.nada.kth.se/lexin/service?searchinfo=<dir>,swe_spa,<word>&output=JSON
```

---

## Known Issues / Tech Debt

| File | Issue | Priority |
|------|-------|----------|
| `WordViewModel.swift` | ~~`ObservableObject` + Combine~~ — migrado a `@Observable @MainActor` | ✅ Done |
| `WordViewModel.swift` | ~~`URLSession.dataTask` + `DispatchQueue`~~ — migrado a `async/await` | ✅ Done |
| `WordViewModel.swift` | ~~`fatalError("Invalid URL")`~~ — reemplazado por `LexinError` | ✅ Done |
| `WordViewModel.swift` | ~~`errorMessage: String`~~ — reemplazado por `error: LexinError?` | ✅ Done |
| `WordViewModel.swift` | `URLSession` inyectado vía `init(session:)` para permitir mocks | ✅ Done |
| `CallDixioTests.swift` | ~~Tests con red real~~ — `MockURLProtocol` cubre todos los casos offline | ✅ Done |
| `Package.swift` | ~~Swift tools 5.7 / iOS 13~~ — actualizado a tools 6.0 / iOS 26 / Swift 6 | ✅ Done |

---

## Development Guidelines

### Concurrency (Swift 6)
- All `@Observable` classes que tocan UI deben ser `@MainActor`
- Llamadas de red usan `async throws`; llámalas con `Task { }` o `.task { }`
- Nunca usar `DispatchQueue`, `URLSession.dataTask`, ni Combine
- Nunca bloquear un hilo — usar `try await Task.sleep(for:)` en lugar de `Thread.sleep`

### Error Handling
- Nunca usar `fatalError` para errores recuperables
- Errores se propagan via `error: LexinError?` en el ViewModel (observable directamente por las vistas)

### Data Models
- All Codable structs must match the Lexin JSON exactly — `CodingKeys` use `UpperCamelCase`
- `LexinEntry` conforms to `Hashable` and `Identifiable`; keep that for SwiftUI list compatibility
- `id` in `LexinEntry` is the `VariantID`, stable across searches

### Testing
- Tests live in `Tests/CallDixioTests/`; they use `MockURLProtocol` and never hit the network
- `PublicAPITests.swift` imports without `@testable` to protect the public API

---

## File Reference Map

```
CallDixio/
├── Package.swift                          ← library product, iOS 26 / macOS 26
├── Sources/
│   └── CallDixio/
│       ├── Data.swift                     ← Codable data models for Lexin JSON
│       ├── LexinClient.swift              ← networking, search(word:direction:)
│       └── WordViewModel.swift            ← @Observable, fetchPosts(word:direction:)
└── Tests/
    └── CallDixioTests/
        └── CallDixioTests.swift           ← view model tests (+ LexinClientTests, PublicAPITests)
```

---

## Next Steps

### Long-term
1. Soporte para pares de idiomas adicionales más allá de `swe_spa`
