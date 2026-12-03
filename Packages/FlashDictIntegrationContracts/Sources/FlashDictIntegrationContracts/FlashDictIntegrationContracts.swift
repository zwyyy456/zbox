import Foundation

public nonisolated enum FlashDictIntegrationContract {
    public static let protocolVersion = 5
}

public nonisolated enum FlashDictBridgeMethod: String, Codable, Sendable {
    case lookup
    case prepareContextualLookup
    case presentContextualLookup
    case updateContextualLookup
    case dismissContextualLookup
    case resource
    case createFlashcard
    case createDictionaryLookupFlashcard
}

public nonisolated struct FlashDictBridgeRequest: Codable, Sendable {
    public let protocolVersion: Int
    public let requestID: UUID
    public let method: FlashDictBridgeMethod
    public let lookup: FlashDictLookupRequest?
    public let resource: FlashDictResourceRequest?
    public let createFlashcard: FlashDictCreateFlashcardRequest?
    public let createDictionaryLookupFlashcard: FlashDictCreateDictionaryLookupFlashcardRequest?

    public static func lookup(term: String, requestID: UUID) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID,
            method: .lookup,
            lookup: FlashDictLookupRequest(term: term),
            resource: nil,
            createFlashcard: nil,
            createDictionaryLookupFlashcard: nil
        )
    }

    public static func prepareContextualLookup(presentationID: UUID, anchor: FlashDictLookupAnchor?, requestID: UUID) -> Self {
        Self(protocolVersion: FlashDictIntegrationContract.protocolVersion, requestID: requestID,
             method: .prepareContextualLookup,
             lookup: FlashDictLookupRequest(term: "", presentationID: presentationID, anchor: anchor),
             resource: nil, createFlashcard: nil, createDictionaryLookupFlashcard: nil)
    }

    public static func presentContextualLookup(
        term: String, context: FlashcardCreationContext?, requestID: UUID, anchor: FlashDictLookupAnchor? = nil, contextIsFragment: Bool = false
    ) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID, method: .presentContextualLookup,
            lookup: FlashDictLookupRequest(term: term, context: context, presentationID: requestID, anchor: anchor, contextIsFragment: contextIsFragment),
            resource: nil, createFlashcard: nil,
            createDictionaryLookupFlashcard: nil
        )
    }

    public static func updateContextualLookup(term: String, context: FlashcardCreationContext, presentationID: UUID, requestID: UUID, contextIsFragment: Bool = false) -> Self {
        Self(protocolVersion: FlashDictIntegrationContract.protocolVersion, requestID: requestID,
             method: .updateContextualLookup,
             lookup: FlashDictLookupRequest(term: term, context: context, presentationID: presentationID, contextIsFragment: contextIsFragment),
             resource: nil, createFlashcard: nil, createDictionaryLookupFlashcard: nil)
    }
    public static func dismissContextualLookup(presentationID: UUID, requestID: UUID) -> Self {
        Self(protocolVersion: FlashDictIntegrationContract.protocolVersion, requestID: requestID,
             method: .dismissContextualLookup,
             lookup: FlashDictLookupRequest(term: "", presentationID: presentationID),
             resource: nil, createFlashcard: nil, createDictionaryLookupFlashcard: nil)
    }

    public static func resource(
        dictionaryStableID: String,
        key: String,
        requestID: UUID
    ) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID,
            method: .resource,
            lookup: nil,
            resource: FlashDictResourceRequest(
                dictionaryStableID: dictionaryStableID,
                key: key
            ),
            createFlashcard: nil,
            createDictionaryLookupFlashcard: nil
        )
    }

    public static func createFlashcard(
        seed: FlashcardSeed,
        context: FlashcardCreationContext,
        requestID: UUID
    ) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID,
            method: .createFlashcard,
            lookup: nil,
            resource: nil,
            createFlashcard: FlashDictCreateFlashcardRequest(
                seed: seed,
                context: context
            ),
            createDictionaryLookupFlashcard: nil
        )
    }

    public static func createDictionaryLookupFlashcard(
        dictionaryStableID: String,
        dictionaryName: String,
        term: String,
        context: FlashcardCreationContext,
        requestID: UUID
    ) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID,
            method: .createDictionaryLookupFlashcard,
            lookup: nil, resource: nil, createFlashcard: nil,
            createDictionaryLookupFlashcard: FlashDictCreateDictionaryLookupFlashcardRequest(
                dictionaryStableID: dictionaryStableID,
                dictionaryName: dictionaryName, term: term, context: context
            )
        )
    }
}

public nonisolated struct FlashDictLookupAnchor: Codable, Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double
    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x; self.y = y; self.width = width; self.height = height
    }
}

public nonisolated struct FlashDictLookupRequest: Codable, Sendable {
    public let term: String
    public let context: FlashcardCreationContext?
    public let presentationID: UUID?
    /// Global desktop coordinates in macOS points, using AppKit's bottom-left origin.
    public let anchor: FlashDictLookupAnchor?
    public let contextIsFragment: Bool?

    public init(term: String, context: FlashcardCreationContext? = nil, presentationID: UUID? = nil, anchor: FlashDictLookupAnchor? = nil, contextIsFragment: Bool = false) {
        self.term = term
        self.context = context
        self.presentationID = presentationID
        self.anchor = anchor
        self.contextIsFragment = contextIsFragment
    }
}

public nonisolated struct FlashDictResourceRequest: Codable, Sendable {
    public let dictionaryStableID: String
    public let key: String

    public init(dictionaryStableID: String, key: String) {
        self.dictionaryStableID = dictionaryStableID
        self.key = key
    }
}

public nonisolated struct FlashDictCreateFlashcardRequest: Codable, Sendable {
    public let seed: FlashcardSeed
    public let context: FlashcardCreationContext

    public init(
        seed: FlashcardSeed,
        context: FlashcardCreationContext
    ) {
        self.seed = seed
        self.context = context
    }
}

public nonisolated struct FlashDictCreateDictionaryLookupFlashcardRequest: Codable, Sendable {
    public let dictionaryStableID: String
    public let dictionaryName: String
    public let term: String
    public let context: FlashcardCreationContext

    public init(dictionaryStableID: String, dictionaryName: String, term: String, context: FlashcardCreationContext) {
        self.dictionaryStableID = dictionaryStableID
        self.dictionaryName = dictionaryName
        self.term = term
        self.context = context
    }
}

public nonisolated struct LookupDocument: Codable, Sendable {
    public let requestID: UUID
    public let dictionaryStableID: String
    public let dictionaryName: String
    public let term: String
    public let htmlDocument: String

    public init(
        requestID: UUID,
        dictionaryStableID: String,
        dictionaryName: String,
        term: String,
        htmlDocument: String
    ) {
        self.requestID = requestID
        self.dictionaryStableID = dictionaryStableID
        self.dictionaryName = dictionaryName
        self.term = term
        self.htmlDocument = htmlDocument
    }
}

public nonisolated struct LookupResource: Codable, Sendable {
    public let data: Data
    public let mimeType: String

    public init(data: Data, mimeType: String) {
        self.data = data
        self.mimeType = mimeType
    }
}

public nonisolated struct FlashDictResourceDescriptor: Codable, Sendable {
    public let mimeType: String
    public let bodyLength: Int

    public init(mimeType: String, bodyLength: Int) {
        self.mimeType = mimeType
        self.bodyLength = bodyLength
    }
}

public nonisolated struct SenseSelection: Codable, Sendable {
    public let selectionID: String
    public let cardSeed: FlashcardSeed

    public init(selectionID: String, cardSeed: FlashcardSeed) {
        self.selectionID = selectionID
        self.cardSeed = cardSeed
    }
}

public nonisolated struct FlashcardSeed: Codable, Sendable {
    public let dictionaryStableID: String
    public let dictionaryName: String
    public let term: String
    public let headerHTML: String?
    public let subHeaderHTML: String?
    public let phraseHeaderHTML: String?
    public let senseHTML: String
    public let senseIndex: Int?
    public let subsenseSelector: String?
    public let resourceTagsVersion: Int
    public let cssTagsHTML: String?
    public let scriptTagsHTML: String?

    public init(
        dictionaryStableID: String,
        dictionaryName: String,
        term: String,
        headerHTML: String?,
        subHeaderHTML: String?,
        phraseHeaderHTML: String?,
        senseHTML: String,
        senseIndex: Int?,
        subsenseSelector: String?,
        resourceTagsVersion: Int,
        cssTagsHTML: String?,
        scriptTagsHTML: String?
    ) {
        self.dictionaryStableID = dictionaryStableID
        self.dictionaryName = dictionaryName
        self.term = term
        self.headerHTML = headerHTML
        self.subHeaderHTML = subHeaderHTML
        self.phraseHeaderHTML = phraseHeaderHTML
        self.senseHTML = senseHTML
        self.senseIndex = senseIndex
        self.subsenseSelector = subsenseSelector
        self.resourceTagsVersion = resourceTagsVersion
        self.cssTagsHTML = cssTagsHTML
        self.scriptTagsHTML = scriptTagsHTML
    }
}

public nonisolated struct FlashcardCreationContext: Codable, Sendable {
    public let sentence: String?
    public let sourceURL: URL?
    public let userNote: String?

    public init(sentence: String?, sourceURL: URL?, userNote: String?) {
        self.sentence = sentence
        self.sourceURL = sourceURL
        self.userNote = userNote
    }
}

public nonisolated enum FlashcardCreationResult: Codable, Sendable, Equatable {
    case added(cardID: UUID)
    case existing(cardID: UUID)
    case rejectedQuota
    case failed(message: String)
}

public nonisolated enum FlashDictIntegrationErrorCode: String, Codable, Sendable {
    case flashDictNotRunning
    case primaryDictionaryUnavailable
    case noResult
    case resourceUnavailable
    case incompatibleProtocol
    case invalidRequest
    case requestFailed
}

public nonisolated struct FlashDictBridgeFailure: Codable, Sendable {
    public let code: FlashDictIntegrationErrorCode
    public let message: String?

    public init(code: FlashDictIntegrationErrorCode, message: String? = nil) {
        self.code = code
        self.message = message
    }
}

public nonisolated struct FlashDictBridgeResponse: Codable, Sendable {
    public let protocolVersion: Int
    public let requestID: UUID
    public let lookupDocument: LookupDocument?
    public let resource: FlashDictResourceDescriptor?
    public let flashcardCreation: FlashcardCreationResult?
    public let failure: FlashDictBridgeFailure?

    public static func contextualLookupPresented(requestID: UUID) -> Self {
        success(requestID: requestID)
    }

    public static func lookup(requestID: UUID, document: LookupDocument) -> Self {
        success(requestID: requestID, lookupDocument: document)
    }

    public static func resource(
        requestID: UUID,
        descriptor: FlashDictResourceDescriptor
    ) -> Self {
        success(requestID: requestID, resource: descriptor)
    }

    public static func flashcardCreation(
        requestID: UUID,
        result: FlashcardCreationResult
    ) -> Self {
        success(requestID: requestID, flashcardCreation: result)
    }

    public static func failure(
        requestID: UUID,
        code: FlashDictIntegrationErrorCode,
        message: String? = nil
    ) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID,
            lookupDocument: nil,
            resource: nil,
            flashcardCreation: nil,
            failure: FlashDictBridgeFailure(code: code, message: message)
        )
    }

    private static func success(
        requestID: UUID,
        lookupDocument: LookupDocument? = nil,
        resource: FlashDictResourceDescriptor? = nil,
        flashcardCreation: FlashcardCreationResult? = nil
    ) -> Self {
        Self(
            protocolVersion: FlashDictIntegrationContract.protocolVersion,
            requestID: requestID,
            lookupDocument: lookupDocument,
            resource: resource,
            flashcardCreation: flashcardCreation,
            failure: nil
        )
    }
}
