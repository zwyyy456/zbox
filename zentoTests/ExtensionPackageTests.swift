import Foundation
import Darwin
import Testing
@testable import zento

struct ExtensionPackageTests {
    private func makePackage(at root: URL, id: String = "org.example.hello", version: String = "1.0.0",
                             capabilities: [String] = []) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let encodedCapabilities = try JSONEncoder().encode(capabilities)
        try Data("""
        {"schemaVersion":1,"id":"\(id)","name":"Hello","version":"\(version)",
        "capabilities":\(String(decoding: encodedCapabilities, as: UTF8.self)),
        "commands":[{"id":"hello","name":"Hello","mode":"task","entry":"main.zsh","interpreter":"/bin/zsh"}]}
        """.utf8).write(to: root.appending(path: "manifest.json"))
        try Data("print hello".utf8).write(to: root.appending(path: "main.zsh"))
    }

    @MainActor @Test func updatePreservesRevocationsAndOnlyAddsApprovedNewCapabilities() async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appending(path: "source")
        let store = ExtensionPackageStore(root: root.appending(path: "installed"))
        let manager = ExtensionManager(coordinator: ClipboardAccessCoordinator(), store: store)
        await manager.load()
        try makePackage(at: source, capabilities: ["storage", "clipboard.read", "selection.read"])
        await manager.prepare(source)
        await manager.install()
        let original = try #require(manager.items.first)
        #expect(original.grants == ["storage", "clipboard.read", "selection.read"])
        #expect(await manager.savePreferences(original, values: [:], grants: ["storage", "selection.read"]))

        try makePackage(at: source, version: "2.0.0", capabilities: ["storage", "clipboard.read", "clipboard.write", "credentials"])
        await manager.prepare(source)
        let candidate = try #require(manager.candidate)
        #expect(candidate.newCapabilities(since: original) == ["clipboard.write", "credentials"])
        await manager.install(approvedNewCapabilities: ["clipboard.write", "clipboard.read"])
        let updated = try #require(try await store.load().first)
        #expect(updated.manifest.version == "2.0.0")
        #expect(updated.grants == ["storage", "clipboard.write"])
    }

    @Test func installationKeepsIdentityAndInvalidUpdateLeavesOldIndex() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appending(path: "source")
        try makePackage(at: source)
        let store = ExtensionPackageStore(root: root.appending(path: "installed"))
        let first = try await store.prepare(source)
        try await store.save([first])
        try makePackage(at: source, version: "2.0.0")
        let second = try await store.prepare(source)
        #expect(first.manifest.commands[0].commandID(in: first.id) == second.manifest.commands[0].commandID(in: second.id))
        try await store.discard(second)
        try FileManager.default.removeItem(at: source.appending(path: "main.zsh"))
        await #expect(throws: (any Error).self) { try await store.prepare(source) }
        #expect(try await store.load().first?.directory == first.directory)
        #expect(FileManager.default.fileExists(atPath: store.packageURL(first).appending(path: "main.zsh").path))
    }

    @Test func rejectsLinksBeforeCopyingContent() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appending(path: "source")
        try makePackage(at: source)
        try FileManager.default.createSymbolicLink(at: source.appending(path: "outside"), withDestinationURL: root)
        let store = ExtensionPackageStore(root: root.appending(path: "installed"))
        await #expect(throws: ExtensionFailure.self) { try await store.prepare(source) }
        #expect(try await store.load().isEmpty)
    }

    @MainActor @Test func commandRegistrationFailureKeepsInstalledVersion() async throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appending(path: "source")
        try makePackage(at: source)
        let store = ExtensionPackageStore(root: root.appending(path: "installed"))
        let manager = ExtensionManager(coordinator: ClipboardAccessCoordinator(), store: store)
        await manager.load()
        await manager.prepare(source)
        await manager.install()
        #expect(manager.items.first?.manifest.version == "1.0.0")
        manager.applyCommands = { _ in
            if manager.items.first?.manifest.version == "2.0.0" { throw ExtensionFailure("Registration failed") }
        }
        try makePackage(at: source, version: "2.0.0")
        await manager.prepare(source)
        await manager.install()
        #expect(manager.error != nil)
        #expect(manager.items.first?.manifest.version == "1.0.0")
        #expect(try await store.load().first?.manifest.version == "1.0.0")
        await manager.discardCandidate()
    }
    @MainActor @Test(arguments: [false, true])
    func persistentRegistrationFailureStillAllowsRemoval(uninstall: Bool) async throws {
        let root = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appending(path: "source")
        try makePackage(at: source)
        let store = ExtensionPackageStore(root: root.appending(path: "installed"))
        let item = try await store.prepare(source)
        try makePackage(at: source, id: "org.example.conflict")
        let conflictingItem = try await store.prepare(source)
        let commandID = item.manifest.commands[0].commandID(in: item.id)
        let conflictingID = conflictingItem.manifest.commands[0].commandID(in: conflictingItem.id)
        try await store.save([item, conflictingItem])
        let manager = ExtensionManager(coordinator: ClipboardAccessCoordinator(), store: store)
        var registeredIDs: Set<CommandID> = [commandID]
        var removedIDs = Set<CommandID>()
        var registry = CommandRegistry()
        manager.applyCommands = { commandIDs in
            registry = CommandRegistry()
            try manager.register(in: registry)
            let requestedIDs = manager.enabledCommandIDs.intersection(commandIDs)
            if requestedIDs.contains(conflictingID) { throw ExtensionFailure("Registration failed") }
            registeredIDs.subtract(commandIDs)
            registeredIDs.formUnion(requestedIDs)
        }
        manager.didCommit = { removedIDs = $0 }
        await manager.load()
        #expect(manager.error != nil)
        #expect(!manager.loadFailed)
        if uninstall { await manager.uninstall(item, deleteData: false) }
        else { await manager.setEnabled(item, false) }
        #expect(manager.error == nil)
        #expect(manager.items.first { $0.id == item.id }?.enabled == (uninstall ? nil : false))
        #expect(try await store.load().first { $0.id == item.id }?.enabled == (uninstall ? nil : false))
        #expect(manager.enabledCommandIDs == [conflictingID])
        #expect(registeredIDs.isEmpty)
        #expect(!registry.descriptors.contains { $0.id == commandID })
        #expect(removedIDs == (uninstall ? [commandID] : []))
        #expect(FileManager.default.fileExists(atPath: store.packageURL(item).path) == !uninstall)
        // The unrelated conflict is still present after the management operation.
        #expect(throws: ExtensionFailure.self) { try manager.applyCommands?([conflictingID]) }
    }

    @Test func extractsDeflateAndRejectsTraversal() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let destination = root.appending(path: "output")
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        let archive = root.appending(path: "package.zip")
        try Data(base64Encoded: "UEsDBBQAAAAIANtgRV1ZkwG9DQAAAAsAAAAIAAAAbWFpbi56c2grKMrMK1HISM3JyQcAUEsBAhQDFAAAAAgA22BFXVmTAb0NAAAACwAAAAgAAAAAAAAAAAAAAIABAAAAAG1haW4uenNoUEsFBgAAAAABAAEANgAAADMAAAAAAA==")!.write(to: archive)
        let quarantine = Array("0081;00000000;zento-test;".utf8)
        #expect(setxattr(archive.path, "com.apple.quarantine", quarantine, quarantine.count, 0, 0) == 0)
        try ExtensionArchive.extract(archive, to: destination)
        var restored = [UInt8](repeating: 0, count: 100)
        let count = getxattr(destination.appending(path: "main.zsh").path, "com.apple.quarantine", &restored, restored.count, 0, 0)
        #expect(count == quarantine.count && Array(restored.prefix(max(0, count))) == quarantine)
        #expect(try String(contentsOf: destination.appending(path: "main.zsh"), encoding: .utf8) == "print hello")
        try Data(base64Encoded: "UEsDBBQAAAAIANtgRV1ZkwG9DQAAAAsAAAAJAAAALi4vZXNjYXBlKyjKzCtRyEjNyckHAFBLAQIUAxQAAAAIANtgRV1ZkwG9DQAAAAsAAAAJAAAAAAAAAAAAAACAAQAAAAAuLi9lc2NhcGVQSwUGAAAAAAEAAQA3AAAANAAAAAAA")!.write(to: archive)
        #expect(throws: ExtensionFailure.self) { try ExtensionArchive.extract(archive, to: destination) }
        #expect(!FileManager.default.fileExists(atPath: root.appending(path: "escape").path))
    }

}
