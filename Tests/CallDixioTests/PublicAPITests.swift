import XCTest
import CallDixio // Deliberately not @testable: this is what a host app sees.

final class PublicAPITests: XCTestCase {

    @MainActor
    func testHostAppCanUseTheLibrary() async {
        let viewModel = WordViewModel()

        // An empty word fails before any network request.
        await viewModel.fetchPosts(word: "  ", dir: "to")

        XCTAssertEqual(viewModel.error, .noMatch)
        let described = viewModel.results.map {
            [$0.id, $0.value, $0.targetLang?.translation, $0.baseLang?.phonetic?.audioURL?.absoluteString]
        }
        XCTAssertTrue(described.isEmpty)
    }
}
