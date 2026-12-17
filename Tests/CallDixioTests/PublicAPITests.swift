import XCTest
import CallDixio // Deliberately not @testable: this is what a host app sees.

final class PublicAPITests: XCTestCase {

    @MainActor
    func testHostAppCanUseTheLibrary() async {
        let viewModel = WordViewModel()

        // An empty word fails before any network request.
        await viewModel.fetchPosts(word: "  ", direction: .swedishToSpanish)

        XCTAssertEqual(viewModel.error, .noMatch)
        let described = viewModel.results.map {
            [$0.id, $0.value, $0.targetLang?.translation, $0.baseLang?.phonetic?.audioURL?.absoluteString]
        }
        XCTAssertTrue(described.isEmpty)
        let related = viewModel.results.map {
            [$0.baseLang?.example?.first?.content, $0.targetLang?.compound?.first?.id,
             $0.baseLang?.inflection?.first?.variant?.first?.description]
        }
        XCTAssertTrue(related.isEmpty)
        _ = WordViewModel(client: LexinClient())
    }
}
