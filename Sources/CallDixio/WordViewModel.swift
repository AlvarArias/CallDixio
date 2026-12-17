//
//  WordViewModel.swift
//  CallDixio
//
//  Created by Alvar Arias on 2023-03-19.
//

import Foundation
import Observation

@Observable
@MainActor
public final class WordViewModel {

    public private(set) var results: [LexinEntry] = []
    public var error: LexinError? = nil

    private let session: URLSession
    /// Identifies the latest search, so that slower, older responses are ignored.
    private var latestRequest = 0

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchPosts(word: String, dir: String) async {
        latestRequest += 1
        let request = latestRequest
        error = nil

        do {
            let entries = try await entries(for: word, dir: dir)
            guard request == latestRequest else { return }
            results = entries
        } catch {
            // A cancelled search is not a failure: leave the state untouched.
            guard request == latestRequest, !Self.isCancellation(error) else { return }
            results = []
            self.error = switch error {
            case let error as LexinError: error
            case is DecodingError: .decodingFailed
            default: .networkError(error.localizedDescription)
            }
        }
    }

    private func entries(for word: String, dir: String) async throws -> [LexinEntry] {
        // Commas separate the fields of `searchinfo`, so a word cannot contain them.
        let term = word.replacingOccurrences(of: ",", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { throw LexinError.noMatch }

        let (data, response) = try await session.data(from: Self.url(word: term, dir: dir))
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw LexinError.invalidResponse
        }

        let decoded = try JSONDecoder().decode(LexinResponse.self, from: data)
        if let result = decoded.result, !result.isEmpty { return result }
        // "no matching" and "no unique matching" come without a `Result` key.
        if decoded.result != nil || decoded.status.hasPrefix("no ") { throw LexinError.noMatch }
        throw LexinError.decodingFailed
    }

    private static func url(word: String, dir: String) throws -> URL {
        let unreserved = CharacterSet(
            charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        guard let dir = dir.addingPercentEncoding(withAllowedCharacters: unreserved),
              let word = word.addingPercentEncoding(withAllowedCharacters: unreserved) else {
            throw LexinError.invalidURL
        }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "lexin.nada.kth.se"
        components.path = "/lexin/service"
        components.percentEncodedQuery = "searchinfo=\(dir),swe_spa,\(word)&output=JSON"

        guard let url = components.url else { throw LexinError.invalidURL }
        return url
    }

    private static func isCancellation(_ error: any Error) -> Bool {
        error is CancellationError || (error as? URLError)?.code == .cancelled
    }
}
