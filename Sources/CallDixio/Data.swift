//
//  File.swift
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
    
    public var id: String = UUID().uuidString
   
    public let variantID: String?
    public let value : String?
    public let type: String?

    public let baseLang: BaseLang?
    public let targetLang: TargetLang?
  
    enum CodingKeys: String, CodingKey {
            case value = "Value"
            case type = "Type"
            case variantID = "VariantID"
            case baseLang = "BaseLang"
            case targetLang = "TargetLang"
        }
}

// MARK: - BaseLang
public struct BaseLang: Hashable, Codable, Sendable {
    public let phonetic: Phonetic?
    public let inflection: [Inflection]?
    public let meaning: String?
    public let illustration: [Illustration]?
    public let comment: String?

    enum CodingKeys: String, CodingKey {
        case phonetic = "Phonetic"
        case inflection = "Inflection"
        case meaning = "Meaning"
        case illustration = "Illustration"
        case comment = "Comment"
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
public struct Inflection: Hashable, Codable, Sendable {
    public let content: String?

    enum CodingKeys: String, CodingKey {
        case content = "Content"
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
public struct TargetLang: Hashable, Codable, Sendable {
    public let translation: String?
    public let synonym: [String]?
    public let comment: String?

    enum CodingKeys: String, CodingKey {
        case translation = "Translation"
        case synonym = "Synonym"
        case comment = "Comment"
    }
}

// MARK: - LexinError
public enum LexinError: Error, Equatable, Sendable {
    case invalidURL
    case invalidResponse
    case noMatch
    case decodingFailed
    case networkError(String)
}

