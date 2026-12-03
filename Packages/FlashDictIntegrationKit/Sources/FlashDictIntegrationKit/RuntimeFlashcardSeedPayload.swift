import Foundation
import FlashDictIntegrationContracts

nonisolated struct RuntimeFlashcardSeedPayload: Decodable, Sendable {
    let selectionID: String
    let dictionaryStableID: String
    let dictName: String
    let term: String
    let headerHtml: String?
    let subHeaderHtml: String?
    let phraseHeaderHtml: String?
    let resourceTagsVersion: Int
    let cssTagsHTML: String?
    let scriptTagsHTML: String?
    let senseHtml: String
    let senseIndex: Int?
    let subsenseSelector: String?

    var selection: SenseSelection {
        SenseSelection(
            selectionID: selectionID,
            cardSeed: FlashcardSeed(
                dictionaryStableID: dictionaryStableID,
                dictionaryName: dictName,
                term: term,
                headerHTML: headerHtml,
                subHeaderHTML: subHeaderHtml,
                phraseHeaderHTML: phraseHeaderHtml,
                senseHTML: senseHtml,
                senseIndex: senseIndex,
                subsenseSelector: subsenseSelector,
                resourceTagsVersion: resourceTagsVersion,
                cssTagsHTML: cssTagsHTML,
                scriptTagsHTML: scriptTagsHTML
            )
        )
    }
}
