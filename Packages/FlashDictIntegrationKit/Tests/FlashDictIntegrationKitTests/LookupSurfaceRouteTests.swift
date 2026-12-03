import Foundation
import FlashDictIntegrationContracts
import Testing

@testable import FlashDictIntegrationKit

struct LookupSurfaceRouteTests {
    @Test
    @MainActor
    func registersCanonicalResourceSchemes() {
        let coordinator = LookupSurfaceCoordinator(
            resourceProvider: StubResourceProvider(),
            onEvent: { _ in }
        )

        let configuration = coordinator.makeConfiguration()

        #expect(configuration.urlSchemeHandler(forURLScheme: "mdict") != nil)
        #expect(configuration.urlSchemeHandler(forURLScheme: "sound") != nil)
    }

    @Test
    func parsesCanonicalResourceRoute() throws {
        let url = try #require(URL(string: "mdict://resource-by-stable/dict/images%2Flogo.svg"))

        let route = try #require(LookupResourceRoute(url: url))

        #expect(route.dictionaryStableID == "dict")
        #expect(route.key == "images/logo.svg")
    }

    @Test
    func parsesCanonicalSoundRoute() throws {
        let url = try #require(URL(string: "sound://by-stable/dict/audio%2Fword.mp3"))

        let route = try #require(LookupResourceRoute(url: url))

        #expect(route.dictionaryStableID == "dict")
        #expect(route.key == "audio/word.mp3")
    }

    @Test
    func mapsRuntimePayloadToFrozenSeed() throws {
        let data = Data(
            """
            {
              "selectionID":"dict:button-4",
              "dictionaryStableID":"dict",
              "dictName":"Dictionary",
              "term":"run",
              "resourceTagsVersion":2,
              "senseHtml":"<span>move quickly</span>",
              "senseIndex":3
            }
            """.utf8
        )

        let payload = try JSONDecoder().decode(RuntimeFlashcardSeedPayload.self, from: data)

        #expect(payload.selection.selectionID == "dict:button-4")
        #expect(payload.selection.cardSeed.senseHTML == "<span>move quickly</span>")
    }
}

private struct StubResourceProvider: FlashDictResourceProviding {
    func loadResource(
        dictionaryStableID: String,
        key: String
    ) async throws -> LookupResource {
        throw FlashDictIntegrationError.resourceUnavailable
    }
}
