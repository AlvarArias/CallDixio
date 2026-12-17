//
//  LexinClient.swift
//  CallDixio
//

import Foundation

/// Talks to the Lexin API. It keeps no state, so it can be used from any actor.
public struct LexinClient: Sendable {

    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    /// Looks up a word and returns at least one entry.
    ///
    /// - Throws: `LexinError`, or `CancellationError` if the task was cancelled.
    public func search(word: String, direction: LexinDirection) async throws -> [LexinEntry] {
        try await search(word: word, code: direction.rawValue)
    }

    /// The API treats any value other than "to" and "from" as a search in both directions.
    @available(*, deprecated, message: "Use search(word:direction:)")
    public func search(word: String, dir: String) async throws -> [LexinEntry] {
        try await search(word: word, code: dir)
    }

    func search(word: String, code: String) async throws -> [LexinEntry] {
        // Commas separate the fields of `searchinfo`, so a word cannot contain them.
        let term = word.replacingOccurrences(of: ",", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { throw LexinError.noMatch }

        let url = try Self.url(word: term, code: code)
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(from: url)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw LexinError.networkError(error.localizedDescription)
        }

        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw LexinError.invalidResponse
        }
        return try Self.entries(from: data)
    }

    private static func entries(from data: Data) throws -> [LexinEntry] {
        guard let decoded = try? JSONDecoder().decode(LexinResponse.self, from: data) else {
            throw LexinError.decodingFailed
        }
        if let result = decoded.result, !result.isEmpty { return result }
        // "no matching" and "no unique matching" come without a `Result` key.
        if decoded.result != nil || decoded.status.hasPrefix("no ") { throw LexinError.noMatch }
        throw LexinError.decodingFailed
    }

    private static func url(word: String, code: String) throws -> URL {
        let unreserved = CharacterSet(
            charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        guard let code = code.addingPercentEncoding(withAllowedCharacters: unreserved),
              let word = word.addingPercentEncoding(withAllowedCharacters: unreserved) else {
            throw LexinError.invalidURL
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "lexin.nada.kth.se"
        components.path = "/lexin/service"
        components.percentEncodedQuery = "searchinfo=\(code),swe_spa,\(word)&output=JSON"

        guard let url = components.url else { throw LexinError.invalidURL }
        return url
    }
}
