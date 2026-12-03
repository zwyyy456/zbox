import Foundation

nonisolated enum CommandRegistryError: Error, Equatable {
    case duplicateID(CommandID)
    case unknownID(CommandID)
}

nonisolated enum CommandExecutionResult {
    case performed
    case notPerformed
}

@MainActor
final class CommandRegistry {
    typealias Performer = @MainActor (CommandContext) async throws -> CommandExecutionResult

    private struct Entry {
        let descriptor: CommandDescriptor
        let perform: Performer
    }

    private var entries: [CommandID: Entry] = [:]
    private var orderedIDs: [CommandID] = []

    var descriptors: [CommandDescriptor] {
        orderedIDs.compactMap { entries[$0]?.descriptor }
    }

    func register(
        _ descriptor: CommandDescriptor,
        perform: @escaping @MainActor (CommandContext) async throws -> Void
    ) throws {
        try registerWithResult(descriptor) { context in
            try await perform(context)
            return .performed
        }
    }

    func registerWithResult(
        _ descriptor: CommandDescriptor,
        perform: @escaping Performer
    ) throws {
        guard entries[descriptor.id] == nil else {
            throw CommandRegistryError.duplicateID(descriptor.id)
        }

        entries[descriptor.id] = Entry(descriptor: descriptor, perform: perform)
        orderedIDs.append(descriptor.id)
    }

    @discardableResult
    func execute(_ id: CommandID, context: CommandContext) async throws -> CommandExecutionResult {
        guard let entry = entries[id] else {
            throw CommandRegistryError.unknownID(id)
        }
        return try await entry.perform(context)
    }
}
