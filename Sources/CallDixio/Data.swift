//
//  Data.swift
//  
//
//  Created by Alvar Arias on 2023-03-19.
//

import Foundation

// MARK: - Response
/// Root of a Lexin response. When nothing matches, the API only sends `Status`.
struct LexinResponse: Decodable {

    let status: String
    let result: [LexinEntry]?

    enum CodingKeys: String, CodingKey {
        case status = "Status"
        case result = "Result"
    }
}

// MARK: - LexinEntry
public struct LexinEntry: Hashable, Identifiable, Codable, Sendable {
    
    /// Lexin's `VariantID`, so the same entry keeps its identity across searches.
    public var id: String {
        variantID ?? [value, type, variant].compactMap { $0 }.joined(separator: "-")
    }
   
    public let variantID: String?
    public let value : String?
    public let type: String?
    /// Number that tells apart entries spelled the same way.
    public let variant: String?

    public let baseLang: BaseLang?
    public let targetLang: TargetLang?
  
    enum CodingKeys: String, CodingKey {
            case value = "Value"
            case type = "Type"
            case variant = "Variant"
            case variantID = "VariantID"
            case baseLang = "BaseLang"
            case targetLang = "TargetLang"
        }
}

// MARK: - BaseLang
/// Data in the source language (Swedish).
public struct BaseLang: Hashable, Codable, Sendable {
    public let phonetic: Phonetic?
    public let inflection: [Inflection]?
    public let meaning: String?
    public let explanation: String?
    public let comment: String?
    public let usage: String?
    public let graminfo: String?
    public let alternate: String?
    public let antonym: [String]?
    public let example: [Phrase]?
    public let idiom: [Phrase]?
    public let compound: [RelatedWord]?
    public let derivation: [RelatedWord]?
    public let reference: [CrossReference]?
    public let illustration: [Illustration]?

    enum CodingKeys: String, CodingKey {
        case phonetic = "Phonetic"
        case inflection = "Inflection"
        case meaning = "Meaning"
        case explanation = "Explanation"
        case comment = "Comment"
        case usage = "Usage"
        case graminfo = "Graminfo"
        case alternate = "Alternate"
        case antonym = "Antonym"
        case example = "Example"
        case idiom = "Idiom"
        case compound = "Compound"
        case derivation = "Derivation"
        case reference = "Reference"
        case illustration = "Illustration"
    }
}

// MARK: - Illustration
public struct Illustration: Hashable, Codable, Sendable {
    public let type: String?
    public let value: String?

    enum CodingKeys: String, CodingKey {
        case type = "Type"
        case value = "Value"
    }
}

// MARK: - Inflection
/// One inflected form of the word.
public struct Inflection: Hashable, Codable, Sendable {
    public let content: String?
    public let variant: [InflectionVariant]?

    enum CodingKeys: String, CodingKey {
        case content = "Content"
        case variant = "Variant"
    }
}

// MARK: - InflectionVariant
/// Alternative spelling of an inflected form.
public struct InflectionVariant: Hashable, Codable, Sendable {
    public let content: String?
    public let description: String?

    enum CodingKeys: String, CodingKey {
        case content = "Content"
        case description = "Description"
    }
}

// MARK: - Phonetic
public struct Phonetic: Hashable, Codable, Sendable {
    public let file: String?
    public let content: String?

    enum CodingKeys: String, CodingKey {
        case file = "File"
        case content = "Content"
    }

    /// Audio URL over HTTPS. Lexin sends `http` links, which ATS blocks by default.
    public var audioURL: URL? {
        guard let file, var components = URLComponents(string: file) else { return nil }
        if components.scheme == "http" { components.scheme = "https" }
        return components.url
    }
}

// MARK: - TargetLang
/// Data in the target language (Spanish).
public struct TargetLang: Hashable, Codable, Sendable {
    public let translation: String?
    public let synonym: [String]?
    public let explanation: String?
    public let comment: String?
    public let example: [Phrase]?
    public let idiom: [Phrase]?
    public let compound: [RelatedWord]?
    public let derivation: [RelatedWord]?

    enum CodingKeys: String, CodingKey {
        case translation = "Translation"
        case synonym = "Synonym"
        case explanation = "Explanation"
        case comment = "Comment"
        case example = "Example"
        case idiom = "Idiom"
        case compound = "Compound"
        case derivation = "Derivation"
    }
}

// MARK: - Phrase
/// An example or idiom. The same `id` links the Swedish text with its Spanish translation.
public struct Phrase: Hashable, Codable, Sendable {
    public let content: String?
    public let id: String?

    enum CodingKeys: String, CodingKey {
        case content = "Content"
        case id = "ID"
    }
}

// MARK: - RelatedWord
/// A compound or derived word. The same `id` links the Swedish word with its Spanish translation.
public struct RelatedWord: Hashable, Codable, Sendable {
    public let content: String?
    public let id: String?
    public let inflection: [String]?

    enum CodingKeys: String, CodingKey {
        case content = "Content"
        case id = "ID"
        case inflection = "Inflection"
    }
}

// MARK: - CrossReference
/// A pointer to another entry, such as "see".
public struct CrossReference: Hashable, Codable, Sendable {
    public let type: String?
    public let value: String?

    enum CodingKeys: String, CodingKey {
        case type = "Type"
        case value = "Value"
    }
}

// MARK: - LexinDirection
/// Which language the searched word is written in.
public enum LexinDirection: String, CaseIterable, Sendable {
    case swedishToSpanish = "to"
    case spanishToSwedish = "from"
    case both = "both"
}

// MARK: - LexinError
public enum LexinError: Error, Equatable, Sendable {
    case invalidURL
    case invalidResponse
    case noMatch
    case decodingFailed
    case networkError(String)
}

