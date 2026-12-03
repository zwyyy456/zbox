import Foundation
import FlashDictIntegrationContracts
@preconcurrency import Network
import Testing

@testable import FlashDictIntegrationKit

struct FlashDictBridgeClientTests {
    @MainActor
    @Test func windowRequestsPreservePresentationIdentityAndDesktopAnchor() async throws {
        let id = UUID()
        let context = FlashcardCreationContext(sentence: "A complete context.", sourceURL: URL(string: "https://example.com/article"), userNote: nil)
        let transport = StubTransport { data in
            let request = try JSONDecoder().decode(FlashDictBridgeRequest.self, from: data.trimmingTrailingNewline())
            #expect(request.protocolVersion == 5)
            #expect(request.lookup?.presentationID == id)
            switch request.method {
            case .prepareContextualLookup:
                #expect(request.lookup?.term == "")
                #expect(request.lookup?.anchor == FlashDictLookupAnchor(x: -600, y: 40, width: 30, height: 20))
            case .presentContextualLookup:
                #expect(request.lookup?.contextIsFragment == true)
                #expect(request.lookup?.anchor == FlashDictLookupAnchor(x: -600, y: 40, width: 30, height: 20))
                #expect(request.lookup?.context?.sentence == context.sentence)
            case .updateContextualLookup:
                #expect(request.lookup?.term == "word")
                #expect(request.lookup?.context?.sourceURL == context.sourceURL)
            case .dismissContextualLookup: break
            default: Issue.record("Unexpected window request")
            }
            return FlashDictBridgeResponseFrame(response: .contextualLookupPresented(requestID: request.requestID), body: Data())
        }
        let client = FlashDictBridgeClient(socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"), transport: transport)
        try await client.prepareContextualLookup(presentationID: id, anchor: CGRect(x: -600, y: 40, width: 30, height: 20))
        try await client.presentContextualLookup(term: "word", context: context, requestID: id, anchor: CGRect(x: -600, y: 40, width: 30, height: 20), contextIsFragment: true)
        try await client.updateContextualLookup(term: "word", context: context, presentationID: id)
        try await client.dismissContextualLookup(presentationID: id)
    }

    @MainActor
    @Test
    func lookupReceivesFastLargeSocketResponse() async throws {
        let requestID = UUID(uuidString: "00000000-0000-0000-0000-000000000002")!
        let expectedHTML = String(repeating: "x", count: 128 * 1024)
        var responseData = try JSONEncoder().encode(
            FlashDictBridgeResponse.lookup(
                requestID: requestID,
                document: LookupDocument(
                    requestID: requestID,
                    dictionaryStableID: "dict",
                    dictionaryName: "Dictionary",
                    term: "hope",
                    htmlDocument: expectedHTML
                )
            )
        )
        responseData.append(Data("\n".utf8))

        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(
            at: temporaryDirectory,
            withIntermediateDirectories: true
        )
        let socketURL = temporaryDirectory.appending(path: "bridge.sock")
        let server = ImmediateResponseSocketServer(
            socketURL: socketURL,
            responseData: responseData
        )
        defer {
            server.stop()
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
        try await server.start()

        let client = FlashDictBridgeClient(socketURL: socketURL)
        let document = try await client.lookup(term: "hope", requestID: requestID)

        #expect(document.htmlDocument == expectedHTML)
    }

    @Test
    func lookupReturnsDocumentFromMatchingResponse() async throws {
        let requestID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let expected = LookupDocument(
            requestID: requestID,
            dictionaryStableID: "dict",
            dictionaryName: "Dictionary",
            term: "run",
            htmlDocument: "<html></html>"
        )
        let transport = StubTransport { requestData in
            let request = try JSONDecoder().decode(
                FlashDictBridgeRequest.self,
                from: requestData.trimmingTrailingNewline()
            )
            #expect(request.method == .lookup)
            return FlashDictBridgeResponseFrame(
                response: FlashDictBridgeResponse.lookup(
                    requestID: request.requestID,
                    document: expected
                ),
                body: Data()
            )
        }
        let client = FlashDictBridgeClient(
            socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"),
            transport: transport
        )

        let document = try await client.lookup(term: "run", requestID: requestID)

        #expect(document.dictionaryStableID == expected.dictionaryStableID)
        #expect(document.htmlDocument == expected.htmlDocument)
    }

    @Test
    func lookupMapsServerFailure() async throws {
        let transport = StubTransport { requestData in
            let request = try JSONDecoder().decode(
                FlashDictBridgeRequest.self,
                from: requestData.trimmingTrailingNewline()
            )
            return FlashDictBridgeResponseFrame(
                response: FlashDictBridgeResponse.failure(
                    requestID: request.requestID,
                    code: .primaryDictionaryUnavailable
                ),
                body: Data()
            )
        }
        let client = FlashDictBridgeClient(
            socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"),
            transport: transport
        )

        await #expect(throws: FlashDictIntegrationError.primaryDictionaryUnavailable) {
            try await client.lookup(term: "run", requestID: UUID())
        }
    }

    @Test
    func lookupPreservesCancellation() async {
        let transport = StubTransport { _ in
            throw CancellationError()
        }
        let client = FlashDictBridgeClient(
            socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"),
            transport: transport
        )

        await #expect(throws: CancellationError.self) {
            try await client.lookup(term: "run", requestID: UUID())
        }
    }

    @Test
    func lookupDoesNotReportTransportFailureAsNotRunning() async {
        let transport = StubTransport { _ in
            throw TestTransportError.failed
        }
        let client = FlashDictBridgeClient(
            socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"),
            transport: transport
        )

        await #expect(throws: FlashDictIntegrationError.requestFailed(message: nil)) {
            try await client.lookup(term: "run", requestID: UUID())
        }
    }

    @Test
    func createFlashcardReturnsSynchronousResult() async throws {
        let cardID = UUID()
        let transport = StubTransport { requestData in
            let request = try JSONDecoder().decode(
                FlashDictBridgeRequest.self,
                from: requestData.trimmingTrailingNewline()
            )
            #expect(request.method == .createFlashcard)
            #expect(request.createFlashcard?.seed.senseHTML == "<span>move quickly</span>")
            return FlashDictBridgeResponseFrame(
                response: FlashDictBridgeResponse.flashcardCreation(
                    requestID: request.requestID,
                    result: .added(cardID: cardID)
                ),
                body: Data()
            )
        }
        let client = FlashDictBridgeClient(
            socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"),
            transport: transport
        )
        let seed = FlashcardSeed(
            dictionaryStableID: "dict",
            dictionaryName: "Dictionary",
            term: "run",
            headerHTML: nil,
            subHeaderHTML: nil,
            phraseHeaderHTML: nil,
            senseHTML: "<span>move quickly</span>",
            senseIndex: 1,
            subsenseSelector: nil,
            resourceTagsVersion: 2,
            cssTagsHTML: nil,
            scriptTagsHTML: nil
        )

        let result = try await client.createFlashcard(
            seed: seed,
            context: FlashcardCreationContext(
                sentence: nil,
                sourceURL: nil,
                userNote: nil
            )
        )

        #expect(result == .added(cardID: cardID))
    }

    @Test
    func dictionaryLookupCreationPreservesIdentityAndExistingResult() async throws {
        let cardID = UUID()
        let deliveryID = UUID()
        let transport = StubTransport { requestData in
            let request = try JSONDecoder().decode(FlashDictBridgeRequest.self, from: requestData.trimmingTrailingNewline())
            #expect(request.requestID == deliveryID)
            #expect(request.method == .createDictionaryLookupFlashcard)
            #expect(request.createFlashcard == nil)
            #expect(request.createDictionaryLookupFlashcard?.dictionaryStableID == "displayed")
            #expect(request.createDictionaryLookupFlashcard?.dictionaryName == "Displayed")
            #expect(request.createDictionaryLookupFlashcard?.term == "run")
            #expect(request.createDictionaryLookupFlashcard?.context.sentence == "I run.")
            return FlashDictBridgeResponseFrame(response: .flashcardCreation(
                requestID: request.requestID, result: .existing(cardID: cardID)
            ), body: Data())
        }
        let client = FlashDictBridgeClient(socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"), transport: transport)
        let result = try await client.createDictionaryLookupFlashcard(
            dictionaryStableID: "displayed", dictionaryName: "Displayed", term: "run",
            context: FlashcardCreationContext(sentence: "I run.", sourceURL: nil, userNote: nil),
            requestID: deliveryID
        )
        #expect(result == .existing(cardID: cardID))
    }

    @Test
    func repeatedResourceRequestUsesProcessCache() async throws {
        let expectedData = Data("body{}".utf8)
        let transport = CountingResourceTransport(
            data: expectedData,
            mimeType: "text/css"
        )
        let client = FlashDictBridgeClient(
            socketURL: URL(fileURLWithPath: "/tmp/bridge.sock"),
            transport: transport
        )

        let first = try await client.loadResource(
            dictionaryStableID: "dict",
            key: "styles/main.css"
        )
        let second = try await client.loadResource(
            dictionaryStableID: "dict",
            key: "styles/main.css"
        )
        let exchangeCount = await transport.exchangeCount

        #expect(first.data == expectedData)
        #expect(second.data == expectedData)
        #expect(exchangeCount == 1)
    }

    @MainActor
    @Test
    func resourceFrameParsesHeaderAndBodyFromTheSameChunk() async throws {
        let expectedData = Data([0x00, 0x0A, 0xFF, 0x42])
        let server = try await makeResourceServer(
            bodyChunks: [expectedData],
            combineHeaderAndFirstBodyChunk: true
        )
        defer { server.stop() }

        let client = FlashDictBridgeClient(socketURL: server.socketURL)
        let resource = try await client.loadResource(
            dictionaryStableID: "dict",
            key: "font.otf"
        )

        #expect(resource.data == expectedData)
        #expect(resource.mimeType == "font/otf")
    }

    @MainActor
    @Test
    func resourceFrameParsesBodyAcrossChunks() async throws {
        let expectedData = Data(repeating: 0xAB, count: 2 * 1024 * 1024)
        let splitIndex = expectedData.index(
            expectedData.startIndex,
            offsetBy: expectedData.count / 2
        )
        let server = try await makeResourceServer(
            bodyChunks: [
                Data(expectedData[..<splitIndex]),
                Data(expectedData[splitIndex...])
            ]
        )
        defer { server.stop() }

        let client = FlashDictBridgeClient(socketURL: server.socketURL)
        let resource = try await client.loadResource(
            dictionaryStableID: "dict",
            key: "font.otf"
        )

        #expect(resource.data == expectedData)
    }

    @MainActor
    @Test
    func truncatedResourceFrameFails() async throws {
        let server = try await makeResourceServer(
            bodyChunks: [Data([0x01, 0x02, 0x03])],
            declaredBodyLength: 8
        )
        defer { server.stop() }

        let client = FlashDictBridgeClient(socketURL: server.socketURL)

        await #expect(
            throws: FlashDictIntegrationError.requestFailed(message: nil)
        ) {
            try await client.loadResource(
                dictionaryStableID: "dict",
                key: "font.otf"
            )
        }
    }

    @MainActor
    private func makeResourceServer(
        bodyChunks: [Data],
        declaredBodyLength: Int? = nil,
        combineHeaderAndFirstBodyChunk: Bool = false
    ) async throws -> ImmediateResponseSocketServer {
        let temporaryDirectory = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(
            at: temporaryDirectory,
            withIntermediateDirectories: true
        )
        let bodyLength = declaredBodyLength ?? bodyChunks.reduce(0) { $0 + $1.count }
        let server = ImmediateResponseSocketServer(
            socketURL: temporaryDirectory.appending(path: "bridge.sock"),
            responseProvider: { requestData in
                let request = try JSONDecoder().decode(
                    FlashDictBridgeRequest.self,
                    from: requestData.trimmingTrailingNewline()
                )
                var header = try Self.resourceHeader(
                    requestID: request.requestID,
                    bodyLength: bodyLength
                )
                var chunks = bodyChunks
                if combineHeaderAndFirstBodyChunk, let first = chunks.first {
                    header.append(first)
                    chunks.removeFirst()
                }
                return [header] + chunks
            },
            temporaryDirectory: temporaryDirectory
        )
        try await server.start()
        return server
    }

    private static func resourceHeader(
        requestID: UUID,
        bodyLength: Int
    ) throws -> Data {
        var data = try JSONEncoder().encode(
            FlashDictBridgeResponse.resource(
                requestID: requestID,
                descriptor: FlashDictResourceDescriptor(
                    mimeType: "font/otf",
                    bodyLength: bodyLength
                )
            )
        )
        data.append(Data("\n".utf8))
        return data
    }
}

@MainActor
private final class ImmediateResponseSocketServer {
    let socketURL: URL
    private let responseProvider: @MainActor @Sendable (Data) throws -> [Data]
    private let temporaryDirectory: URL?
    private var listener: NWListener?
    private var connection: NWConnection?
    private var startContinuation: CheckedContinuation<Void, Error>?

    init(socketURL: URL, responseData: Data) {
        self.socketURL = socketURL
        self.responseProvider = { _ in [responseData] }
        self.temporaryDirectory = nil
    }

    init(
        socketURL: URL,
        responseProvider: @MainActor @escaping @Sendable (Data) throws -> [Data],
        temporaryDirectory: URL
    ) {
        self.socketURL = socketURL
        self.responseProvider = responseProvider
        self.temporaryDirectory = temporaryDirectory
    }

    func start() async throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .unix(path: socketURL.path)
        let listener = try NWListener(using: parameters)
        self.listener = listener

        try await withCheckedThrowingContinuation { continuation in
            startContinuation = continuation
            listener.stateUpdateHandler = { [weak self] state in
                Task { @MainActor in
                    self?.handleListenerState(state)
                }
            }
            listener.newConnectionHandler = { [weak self] connection in
                Task { @MainActor in
                    self?.accept(connection)
                }
            }
            listener.start(queue: .global(qos: .userInitiated))
        }
    }

    func stop() {
        listener?.stateUpdateHandler = nil
        listener?.newConnectionHandler = nil
        listener?.cancel()
        listener = nil
        connection?.cancel()
        connection = nil
        if let temporaryDirectory {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
    }

    private func handleListenerState(_ state: NWListener.State) {
        switch state {
        case .ready:
            startContinuation?.resume()
            startContinuation = nil
        case .failed(let error):
            startContinuation?.resume(throwing: error)
            startContinuation = nil
        default:
            break
        }
    }

    private func accept(_ connection: NWConnection) {
        self.connection = connection
        connection.start(queue: .global(qos: .userInitiated))
        connection.receive(
            minimumIncompleteLength: 1,
            maximumLength: 1024 * 1024
        ) { [weak self, weak connection] data, _, _, error in
            Task { @MainActor in
                guard error == nil, let data, data.isEmpty == false,
                      let self, let connection else {
                    connection?.cancel()
                    return
                }
                do {
                    let chunks = try self.responseProvider(data)
                    self.send(chunks: chunks, on: connection)
                } catch {
                    connection.cancel()
                }
            }
        }
    }

    private func send(
        chunks: [Data],
        on connection: NWConnection
    ) {
        guard chunks.isEmpty == false else {
            connection.cancel()
            return
        }
        for chunkIndex in chunks.indices {
            let isFinal = chunkIndex == chunks.index(before: chunks.endIndex)
            connection.send(
                content: chunks[chunkIndex],
                contentContext: .defaultMessage,
                isComplete: isFinal,
                completion: .contentProcessed { [weak connection] error in
                    Task { @MainActor in
                        guard error == nil, let connection else {
                            connection?.cancel()
                            return
                        }
                        if isFinal {
                            connection.cancel()
                        }
                    }
                }
            )
        }
    }
}

private actor CountingResourceTransport: FlashDictBridgeTransporting {
    private(set) var exchangeCount = 0
    private let data: Data
    private let mimeType: String

    init(data: Data, mimeType: String) {
        self.data = data
        self.mimeType = mimeType
    }

    func exchange(
        requestData: Data,
        socketURL: URL
    ) async throws -> FlashDictBridgeResponseFrame {
        exchangeCount += 1
        let request = try JSONDecoder().decode(
            FlashDictBridgeRequest.self,
            from: requestData.trimmingTrailingNewline()
        )
        return FlashDictBridgeResponseFrame(
            response: .resource(
                requestID: request.requestID,
                descriptor: FlashDictResourceDescriptor(
                    mimeType: mimeType,
                    bodyLength: data.count
                )
            ),
            body: data
        )
    }
}

private struct StubTransport: FlashDictBridgeTransporting {
    let handler: @Sendable (Data) async throws -> FlashDictBridgeResponseFrame

    init(
        handler: @escaping @Sendable (Data) async throws -> FlashDictBridgeResponseFrame
    ) {
        self.handler = handler
    }

    func exchange(
        requestData: Data,
        socketURL: URL
    ) async throws -> FlashDictBridgeResponseFrame {
        try await handler(requestData)
    }
}

private enum TestTransportError: Error {
    case failed
}

private extension Data {
    func trimmingTrailingNewline() -> Data {
        last == 0x0A ? dropLast() : self
    }
}
