import XCTest
@testable import CallDixio

/// An entry with every field the API sends, shaped like the real responses.
private let fullEntryJSON = Data(#"""
{ "Status": "found", "Wordbase": "LSL3", "Result": [ {
  "Value": "ord", "Type": "subst.", "Variant": "1", "VariantID": "1",
  "BaseLang": {
    "Phonetic": { "File": "http://example.com/a.mp3", "Content": "o:rd" },
    "Inflection": [ { "Content": "ordet", "Variant": [ { "Content": "orden", "Description": "!" } ] } ],
    "Meaning": "m", "Explanation": "e", "Comment": "c", "Usage": "u", "Graminfo": "g",
    "Alternate": "a", "Antonym": [ "x" ],
    "Example": [ { "Content": "ett exempel", "ID": "10" } ],
    "Idiom": [ { "Content": "ett idiom", "ID": "11" } ],
    "Compound": [ { "Content": "ord|bok", "ID": "12", "Inflection": [ "ord|boken" ] } ],
    "Derivation": [ { "Content": "ordna", "ID": "13" } ],
    "Reference": [ { "Type": "see", "Value": "y" } ],
    "Illustration": [ { "Type": "picture", "Value": "https://example.com/p" } ]
  },
  "TargetLang": {
    "Translation": "palabra", "Synonym": [ "vocablo" ], "Explanation": "e", "Comment": "c",
    "Example": [ { "Content": "un ejemplo", "ID": "10" } ],
    "Idiom": [ { "Content": "un modismo", "ID": "11" } ],
    "Compound": [ { "Content": "diccionario", "ID": "12" } ],
    "Derivation": [ { "Content": "ordenar", "ID": "13" } ]
  }
} ] }
"""#.utf8)

final class LexinClientTests: XCTestCase {

    private var client: LexinClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return LexinClient(session: URLSession(configuration: config))
    }

    private func respond(with data: Data) {
        MockURLProtocol.requestHandler = { request in
            (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!, data)
        }
    }

    /// Re-encoding the decoded entry must give back the original, so no field is dropped.
    func testModelsKeepEveryField() async throws {
        respond(with: fullEntryJSON)

        let entries = try await client.search(word: "ord", direction: .swedishToSpanish)

        let original = try XCTUnwrap(JSONSerialization.jsonObject(with: fullEntryJSON) as? [String: Any])
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(entries))
        XCTAssertEqual(encoded as? NSArray, original["Result"] as? NSArray)
    }

    func testSameEntryKeepsItsIdentityAcrossSearches() async throws {
        respond(with: fullEntryJSON)

        let first = try await client.search(word: "ord", direction: .swedishToSpanish)
        let second = try await client.search(word: "ord", direction: .swedishToSpanish)

        XCTAssertEqual(first.map(\.id), ["1"])
        XCTAssertEqual(first, second)
    }

    func testDirectionsSendTheValuesTheAPIExpects() async throws {
        for (direction, code) in [(LexinDirection.swedishToSpanish, "to"),
                                  (.spanishToSwedish, "from"), (.both, "both")] {
            MockURLProtocol.requestHandler = { request in
                guard request.url!.query!.hasPrefix("searchinfo=\(code),") else { throw URLError(.badURL) }
                return (HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                        fullEntryJSON)
            }

            _ = try await client.search(word: "ord", direction: direction)
        }
    }

    func testSearchThrowsNoMatch() async {
        respond(with: Data(#"{ "Status": "no matching" }"#.utf8))

        do {
            _ = try await client.search(word: "xyzxyz", direction: .swedishToSpanish)
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? LexinError, .noMatch)
        }
    }

    func testCancelledRequestThrowsCancellationError() async {
        MockURLProtocol.requestHandler = { _ in throw URLError(.cancelled) }

        do {
            _ = try await client.search(word: "ord", direction: .swedishToSpanish)
            XCTFail("Expected an error")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }
}
