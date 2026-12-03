import SwiftUI

@MainActor @Observable
final class ExtensionManager {
    let store: ExtensionPackageStore
    private let coordinator: ClipboardAccessCoordinator
    private(set) var items: [ExtensionInstallation] = []
    private(set) var busy = true
    private(set) var loadFailed = false
    private var stopping = false
    var error: String?
    var candidate: ExtensionInstallation?
    @ObservationIgnored var didCommit: ((Set<CommandID>) -> Void)?
    @ObservationIgnored var applyCommands: ((Set<CommandID>) throws -> Void)?
    @ObservationIgnored private var interactiveSessions: [String: ExtensionSession] = [:]
    @ObservationIgnored private var sessions: [String: ExtensionTaskSession] = [:]

    init(coordinator: ClipboardAccessCoordinator, store: ExtensionPackageStore = ExtensionPackageStore()) {
        self.coordinator = coordinator; self.store = store
    }
    var hasRunningTasks: Bool { busy || sessions.values.contains { $0.running } || interactiveSessions.values.contains { $0.hasPendingWork } }
    var shortcutTargets: [CommandShortcutTarget] {
        items.flatMap { item in item.manifest.commands.map { CommandShortcutTarget(id: $0.commandID(in: item.id), title: $0.name) } }
    }
    var enabledCommandIDs: Set<CommandID> {
        Set(items.filter(\.enabled).flatMap { item in item.manifest.commands.map { $0.commandID(in: item.id) } })
    }

    func load() async {
        defer { busy = false }
        do { items = try await store.load(); loadFailed = false }
        catch { self.error = error.localizedDescription; loadFailed = true; return }
        do { try applyCommands?(Set(shortcutTargets.map(\.id))) }
        catch { self.error = error.localizedDescription }
    }

    func prepare(_ url: URL) async {
        guard !stopping, !busy, !loadFailed else { return }
        busy = true; error = nil
        defer { busy = false }
        do { candidate = try await store.prepare(url) }
        catch { self.error = error.localizedDescription }
    }

    func discardCandidate() async {
        guard let item = candidate else { return }
        candidate = nil
        do { try await store.discard(item) } catch { self.error = error.localizedDescription }
    }

    func install(approvedNewCapabilities: Set<String> = []) async {
        guard !stopping, !busy, !loadFailed, var item = candidate else { return }
        busy = true; error = nil
        defer { busy = false }
        let previous = items.first { $0.id == item.id }
        await stop(item.id)
        if let previous {
            item.enabled = previous.enabled
            let added = approvedNewCapabilities.intersection(item.newCapabilities(since: previous))
            let allowed = Set(previous.grants).union(added)
            item.grants = (item.manifest.capabilities ?? []).filter(allowed.contains)
        }
        do {
            try await replace(items.filter { $0.id != item.id } + [item], updating: item.id)
            candidate = nil
            if let previous { try await store.discard(previous) }
        } catch { self.error = error.localizedDescription }
    }

    func setEnabled(_ item: ExtensionInstallation, _ enabled: Bool) async {
        guard !stopping, !busy, !loadFailed else { return }
        busy = true; error = nil
        defer { busy = false }
        do {
            if !enabled { await stop(item.id) }
            if enabled { try item.manifest.checkEnvironment() }
            var next = items
            if let index = next.firstIndex(where: { $0.id == item.id }) { next[index].enabled = enabled }
            try await replace(next, updating: item.id)
        } catch { self.error = error.localizedDescription }
    }

    func uninstall(_ item: ExtensionInstallation, deleteData: Bool) async {
        guard !stopping, !busy, !loadFailed else { return }
        busy = true; error = nil
        defer { busy = false }
        await stop(item.id)
        do {
            try await replace(items.filter { $0.id != item.id }, updating: item.id)
            try await store.discard(item)
            if deleteData { try await dataStore(item.id).deleteAll() }
        } catch { self.error = error.localizedDescription }
    }

    func dataStore(_ id: String) -> ExtensionDataStore { ExtensionDataStore(root: store.dataURL(id), id: id) }

    func savePreferences(_ item: ExtensionInstallation, values: [String: String], grants: [String]) async -> Bool {
        guard !stopping, !busy, !loadFailed else { return false }
        busy = true; error = nil
        defer { busy = false }
        await stop(item.id)
        do {
            let data = dataStore(item.id)
            var ordinary: [String: String] = [:]
            for field in item.manifest.settings ?? [] {
                let value = values[field.id] ?? field.defaultValue ?? ""
                if field.type == "secret" { _ = try await data.credential(field.id, value: value) }
                else { ordinary[field.id] = value }
            }
            try await data.saveSettings(ordinary)
            var next = items
            if let index = next.firstIndex(where: { $0.id == item.id }) {
                next[index].grants = grants.filter { (item.manifest.capabilities ?? []).contains($0) }
            }
            try await replace(next, updating: item.id)
            return true
        } catch { self.error = error.localizedDescription; return false }
    }

    private func replace(_ next: [ExtensionInstallation], updating id: String) async throws {
        let previous = items
        let commandIDs = Set((previous + next).filter { $0.id == id }.flatMap { item in
            item.manifest.commands.map { $0.commandID(in: item.id) }
        })
        items = next
        do {
            try applyCommands?(commandIDs)
            try await store.save(next)
            let oldIDs = Set(previous.flatMap { item in item.manifest.commands.map { $0.commandID(in: item.id) } })
            didCommit?(oldIDs.subtracting(Set(shortcutTargets.map(\.id))))
        } catch {
            items = previous
            do { try applyCommands?(commandIDs) }
            catch { throw ExtensionFailure("The extension change and command restoration failed: \(error.localizedDescription)") }
            throw error
        }
    }

    func register(in registry: CommandRegistry) throws {
        for item in items where item.enabled {
            for command in item.manifest.commands {
                try registry.register(CommandDescriptor(systemImage: "puzzlepiece.extension", id: command.commandID(in: item.id), title: command.name,
                    category: item.manifest.name, subtitle: nil, keywords: command.keywords ?? [])) { [weak self] context in
                        try self?.execute(item.id, commandID: command.id, context: context)
                    }
            }
        }
    }

    private func execute(_ id: String, commandID: String, context: CommandContext) throws {
        guard !stopping, !busy, let item = items.first(where: { $0.id == id && $0.enabled }),
              let command = item.manifest.commands.first(where: { $0.id == commandID }) else { throw ExtensionFailure("The extension is unavailable.") }
        if let session = sessions[id], session.running { session.show(); return }
        if let session = interactiveSessions[id], session.hasPendingWork { session.show(); return }
        interactiveSessions[id]?.stop()
        if command.mode == "interactive" {
            try item.manifest.checkEnvironment()
            sessions[id]?.stop()
            let session = ExtensionSession(command: command, root: store.packageURL(item),
                host: ExtensionHostAPI(installation: item, data: dataStore(item.id), coordinator: coordinator, context: context))
            interactiveSessions[id] = session
            session.show()
            if (command.parameters ?? []).isEmpty { session.start() }
            return
        }
        try item.manifest.checkEnvironment()
        sessions[id]?.stop()
        let session = ExtensionTaskSession(command: command, root: store.packageURL(item), coordinator: coordinator)
        sessions[id] = session
        session.show()
        if (command.parameters ?? []).isEmpty { session.run() }
    }

    private func stop(_ id: String) async {
        let interactive = interactiveSessions.removeValue(forKey: id)
        interactive?.stop(); await interactive?.waitForStop()
        let session = sessions.removeValue(forKey: id)
        session?.stop(); await session?.waitForStop()
    }
    func stop() { stopping = true; for session in interactiveSessions.values { session.stop() }; for session in sessions.values { session.stop() } }
    func waitForStop() async {
        while busy { try? await Task.sleep(for: .milliseconds(50)) }
        for session in interactiveSessions.values { await session.waitForStop() }
        for session in sessions.values { await session.waitForStop() } }
}
