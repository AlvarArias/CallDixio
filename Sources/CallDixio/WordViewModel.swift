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

    private let client: LexinClient
    /// Identifies the latest search, so that slower, older responses are ignored.
    private var latestRequest = 0

    public init(client: LexinClient) {
        self.client = client
    }

    public convenience init(session: URLSession = .shared) {
        self.init(client: LexinClient(session: session))
    }

    public func fetchPosts(word: String, direction: LexinDirection) async {
        await fetch(word: word, code: direction.rawValue)
    }

    @available(*, deprecated, message: "Use fetchPosts(word:direction:)")
    public func fetchPosts(word: String, dir: String) async {
        await fetch(word: word, code: dir)
    }

    private func fetch(word: String, code: String) async {
        latestRequest += 1
        let request = latestRequest
        error = nil

        do {
            let entries = try await client.search(word: word, code: code)
            guard request == latestRequest else { return }
            results = entries
        } catch {
            // A cancelled search is not a failure: leave the state untouched.
            guard request == latestRequest, !(error is CancellationError) else { return }
            results = []
            self.error = error as? LexinError ?? .networkError(error.localizedDescription)
        }
    }
}
