import XCTest
@testable import CallDixio

// MARK: - MockURLProtocol

final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    nonisolated(unsafe) static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = MockURLProtocol.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            let delay: Duration = request.url!.absoluteString.contains("slow") ? .milliseconds(300) : .zero
            Task {
                try? await Task.sleep(for: delay)
                client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                client?.urlProtocol(self, didLoad: data)
                client?.urlProtocolDidFinishLoading(self)
            }
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Helpers

private func makeMockSession() -> URLSession {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [MockURLProtocol.self]
    return URLSession(configuration: config)
}

private let validJSON = """
{
  "Status": "found",
  "Wordbase": "LSL3",
  "Result": [
    {
      "Value": "katt",
      "Type": "word",
      "VariantID": "1",
      "BaseLang": { "Meaning": "cat" },
      "TargetLang": { "Translation": "gato" }
    }
  ]
}
""".data(using: .utf8)!

// Real responses from the API when there is no match: no `Result` key.
private let noMatchJSON = Data(#"{ "Status": "no matching" }"#.utf8)
private let noUniqueMatchJSON = Data(#"{ "Status": "no unique matching", "Wordbase": "LSL3" }"#.utf8)

private func makeResponse(statusCode: Int = 200) -> HTTPURLResponse {
    HTTPURLResponse(url: URL(string: "http://example.com")!, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
}

// MARK: - Tests

final class CallDixioTests: XCTestCase {

    @MainActor
    func testFetchPostsReturnsResults() async throws {
        MockURLProtocol.requestHandler = { _ in (makeResponse(), validJSON) }
        let viewModel = WordViewModel(session: makeMockSession())

        await viewModel.fetchPosts(word: "katt", direction: .swedishToSpanish)

        XCTAssertGreaterThan(viewModel.results.count, 0)
        XCTAssertNil(viewModel.error)
    }

    @MainActor
    func testNoMatchClearsPreviousResults() async throws {
        let viewModel = WordViewModel(session: makeMockSession())

        for body in [noMatchJSON, noUniqueMatchJSON] {
            MockURLProtocol.requestHandler = { _ in (makeResponse(), validJSON) }
            await viewModel.fetchPosts(word: "katt", direction: .swedishToSpanish)
            MockURLProtocol.requestHandler = { _ in (makeResponse(), body) }
            await viewModel.fetchPosts(word: "xyzxyz", direction: .swedishToSpanish)

            XCTAssertTrue(viewModel.results.isEmpty)
            XCTAssertEqual(viewModel.error, .noMatch)
        }
    }

    @MainActor
    func testFetchPostsInvalidResponseSetsError() async throws {
        MockURLProtocol.requestHandler = { _ in (makeResponse(statusCode: 500), Data()) }
        let viewModel = WordViewModel(session: makeMockSession())

        await viewModel.fetchPosts(word: "katt", direction: .swedishToSpanish)

        XCTAssertEqual(viewModel.error, .invalidResponse)
    }

    @MainActor
    func testFetchPostsMalformedJSONSetsDecodingFailed() async throws {
        MockURLProtocol.requestHandler = { _ in (makeResponse(), Data("not json".utf8)) }
        let viewModel = WordViewModel(session: makeMockSession())

        await viewModel.fetchPosts(word: "katt", direction: .swedishToSpanish)

        XCTAssertEqual(viewModel.error, .decodingFailed)
    }

    @MainActor
    func testURLUsesHTTPSAndEncodesWord() async throws {
        MockURLProtocol.requestHandler = { request in
            let url = request.url!.absoluteString
            let expected = "https://lexin.nada.kth.se/lexin/service?searchinfo=to,swe_spa,g%C3%A5%20a%26b%23&output=JSON"
            guard url == expected else { throw URLError(.badURL) }
            return (makeResponse(), validJSON)
        }
        let viewModel = WordViewModel(session: makeMockSession())

        await viewModel.fetchPosts(word: " gå,a&b# ", direction: .swedishToSpanish)

        XCTAssertNil(viewModel.error)
        XCTAssertEqual(viewModel.results.count, 1)
    }

    @MainActor
    func testOlderResponseDoesNotOverwriteNewerOne() async throws {
        MockURLProtocol.requestHandler = { request in
            let isSlow = request.url!.absoluteString.contains("slow")
            return (makeResponse(), isSlow ? noMatchJSON : validJSON)
        }
        let viewModel = WordViewModel(session: makeMockSession())

        let older = Task { await viewModel.fetchPosts(word: "slow", direction: .swedishToSpanish) }
        try await Task.sleep(for: .milliseconds(50))
        await viewModel.fetchPosts(word: "katt", direction: .swedishToSpanish)
        await older.value

        XCTAssertEqual(viewModel.results.count, 1)
        XCTAssertNil(viewModel.error)
    }

    @MainActor
    func testCancelledSearchIsNotAnError() async throws {
        MockURLProtocol.requestHandler = { _ in throw URLError(.cancelled) }
        let viewModel = WordViewModel(session: makeMockSession())

        await viewModel.fetchPosts(word: "katt", direction: .swedishToSpanish)

        XCTAssertNil(viewModel.error)
    }

    func testAudioURLIsUpgradedToHTTPS() {
        let phonetic = Phonetic(file: "http://lexin.nada.kth.se/sound/v2/205567_1.mp3", content: nil)

        XCTAssertEqual(phonetic.audioURL?.absoluteString, "https://lexin.nada.kth.se/sound/v2/205567_1.mp3")
    }
}
