import Foundation
import Testing
@testable import zento

@MainActor
struct HotkeyConfigurationTests {
    @Test func rejectedCommandDuringStartupLeavesRootShortcutAvailable() throws {
        let suite = "HotkeyConfigurationTests.startup.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let target = try #require(DeveloperToolsPlugin.shortcutTargets.first)
        let occupied = Hotkey(keyCode: 35, modifiers: HotkeyModifiers.control | HotkeyModifiers.option)
        HotkeyConfigurationStore(defaults: defaults).setCommandHotkey(occupied, for: target.id)
        let registrar = RecordingHotkeyRegistrar()
        registrar.rejectedHotkey = occupied
        let environment = AppEnvironment(defaults: defaults, hotkeyRegistrar: registrar)

        try environment.registerRootSearchHotkey()
        environment.updateApplications([])

        #expect(registrar.active["root-search"] == .defaultRootSearch)
        #expect(registrar.active[target.id.rawValue] == nil)
        #expect(environment.hotkeys.shortcutRegistrationError?.contains(target.title) == true)
        let newRoot = Hotkey(keyCode: 36, modifiers: HotkeyModifiers.control | HotkeyModifiers.option)
        environment.hotkeys.setRootSearchHotkey(newRoot)
        #expect(registrar.active["root-search"] == newRoot)
        #expect(environment.hotkeys.rootSearchHotkeyError == nil)
    }

    @Test(arguments: ["filesearch", "snippets", "scripts", "quicklinks"])
    func disablingDoesNotRegisterOtherHotkeys(feature: String) throws {
        let suite = "HotkeyConfigurationTests.disable.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: feature + ".enabled")
        let registrar = FailingHotkeyRegistrar()
        registrar.shouldFail = true
        let environment = AppEnvironment(defaults: defaults, hotkeyRegistrar: registrar)
        switch feature {
        case "filesearch": environment.setFileSearchEnabled(false)
        case "snippets": environment.setSnippetsEnabled(false)
        case "scripts": environment.setScriptCommandsEnabled(false)
        default: environment.setQuicklinksEnabled(false)
        }
        #expect(!defaults.bool(forKey: feature + ".enabled"))
        #expect(registrar.replacements == 0)
    }

    @Test
    func persistsArbitraryHotkeysAndIgnoresUnknownCommands() throws {
        let suiteName = "HotkeyConfigurationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let knownID = CommandID("window.left-half")
        let unknownID = CommandID("removed.command")
        let root = Hotkey(keyCode: 35, modifiers: HotkeyModifiers.command | HotkeyModifiers.option)
        let command = Hotkey(keyCode: 123, modifiers: HotkeyModifiers.control)
        let updatedCommand = Hotkey(keyCode: 125, modifiers: HotkeyModifiers.control)
        let unknown = Hotkey(keyCode: 124, modifiers: HotkeyModifiers.control)
        var store = HotkeyConfigurationStore(defaults: defaults)

        #expect(store.rootSearchHotkey() == .defaultRootSearch)
        #expect(store.commandHotkeys(for: [knownID]).isEmpty)

        store.setRootSearchHotkey(root)
        store.setCommandHotkey(command, for: knownID)
        store.setCommandHotkey(unknown, for: unknownID)
        store = HotkeyConfigurationStore(defaults: defaults)

        #expect(store.rootSearchHotkey() == root)
        #expect(store.commandHotkeys(for: [knownID]) == [knownID: command])
        #expect(store.commandHotkeys(for: [knownID])[unknownID] == nil)

        store.setCommandHotkey(updatedCommand, for: knownID)
        store = HotkeyConfigurationStore(defaults: defaults)
        #expect(store.commandHotkeys(for: [knownID]) == [knownID: updatedCommand])

        store.setCommandHotkey(nil, for: knownID)
        #expect(store.commandHotkeys(for: [knownID]).isEmpty)
    }

    @Test
    func discardsLegacyPresetValuesWithoutMigration() throws {
        let suiteName = "HotkeyConfigurationTests.legacy.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set("commandShiftSpace", forKey: "hotkey.root-search")

        let store = HotkeyConfigurationStore(defaults: defaults)

        #expect(store.rootSearchHotkey() == .defaultRootSearch)
        #expect(defaults.object(forKey: "hotkey.root-search") == nil)
    }

    @Test
    func rejectsUnsafeUserShortcutsAndInternalConflicts() {
        let plainLetter = Hotkey(keyCode: 0, modifiers: 0)
        let modifierKey = Hotkey(keyCode: 59, modifiers: HotkeyModifiers.control)
        let duplicate = Hotkey(keyCode: 49, modifiers: HotkeyModifiers.control)

        #expect(throws: HotkeyConfigurationError.modifierRequired) {
            try HotkeyValidator.validateUserShortcut(plainLetter)
        }
        #expect(throws: HotkeyConfigurationError.modifierOnly) {
            try HotkeyValidator.validateUserShortcut(modifierKey)
        }
        #expect(throws: HotkeyConfigurationError.conflict("Root Search", "Left Half")) {
            try HotkeyValidator.validate([
                HotkeyAssignment(owner: "Root Search", hotkey: duplicate),
                HotkeyAssignment(owner: "Left Half", hotkey: duplicate),
                HotkeyAssignment(owner: "Maximize", hotkey: nil),
            ])
        }
    }

    @Test
    func registrationFailureKeepsPreviousModelAndPersistence() throws {
        let suiteName = "HotkeyConfigurationTests.rollback.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let previous = Hotkey.defaultRootSearch
        let replacement = Hotkey(
            keyCode: 35,
            modifiers: HotkeyModifiers.command | HotkeyModifiers.shift
        )
        HotkeyConfigurationStore(defaults: defaults).setRootSearchHotkey(previous)
        let registrar = FailingHotkeyRegistrar()
        let environment = AppEnvironment(defaults: defaults, hotkeyRegistrar: registrar)
        registrar.shouldFail = true

        environment.hotkeys.setRootSearchHotkey(replacement)

        #expect(environment.hotkeys.rootSearchHotkey == previous)
        #expect(HotkeyConfigurationStore(defaults: defaults).rootSearchHotkey() == previous)
    }

    @Test(arguments: [false, true])
    func recordingFailureKeepsPreviousShortcutAndRestoresRegistrations(failOnResume: Bool) throws {
        let suiteName = "HotkeyConfigurationTests.recording.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let registrar = RecordingHotkeyRegistrar()
        let environment = AppEnvironment(defaults: defaults, hotkeyRegistrar: registrar)
        let previous = Hotkey.defaultRootSearch
        let replacement = Hotkey(keyCode: 35, modifiers: HotkeyModifiers.command | HotkeyModifiers.shift)
        let other = Hotkey(keyCode: 8, modifiers: HotkeyModifiers.option)
        try registrar.replace(ids: ["other"], with: [
            HotkeyRegistrationRequest(id: "other", hotkey: other, label: "Other", action: {})
        ])
        environment.hotkeys.setRootSearchHotkey(previous)
        registrar.rejectedHotkey = replacement
        registrar.failNextResume = failOnResume

        environment.hotkeys.setShortcutRecordingActive(true)
        environment.hotkeys.setRootSearchHotkey(replacement)
        environment.hotkeys.setShortcutRecordingActive(false)

        #expect(environment.hotkeys.rootSearchHotkey == previous)
        #expect(HotkeyConfigurationStore(defaults: defaults).rootSearchHotkey() == previous)
        #expect(environment.hotkeys.rootSearchHotkeyError != nil)
        #expect(registrar.active["root-search"] == previous)
        #expect(!registrar.isSuspended)
        #expect(registrar.active["other"] == other)

        registrar.rejectedHotkey = nil
        environment.hotkeys.setShortcutRecordingActive(true)
        environment.hotkeys.setRootSearchHotkey(replacement)
        environment.hotkeys.setShortcutRecordingActive(false)
        #expect(environment.hotkeys.rootSearchHotkey == replacement)
        #expect(HotkeyConfigurationStore(defaults: defaults).rootSearchHotkey() == replacement)
        #expect(registrar.active["root-search"] == replacement)
        #expect(registrar.active["other"] == other)
    }
    @Test
    func applicationHotkeysRestoreReconcileAndClear() throws {
        let suiteName = "HotkeyConfigurationTests.applications.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let application = ApplicationInfo(id: "com.example.alias-test", name: "Test Application",
            bundleIdentifier: "com.example.alias-test", url: URL(filePath: "/Applications/AliasTest.app"))
        let id = ApplicationCommands.id(for: application)
        let hotkey = Hotkey(keyCode: 35, modifiers: HotkeyModifiers.control | HotkeyModifiers.option)
        let registrar = RecordingHotkeyRegistrar()
        let environment = AppEnvironment(defaults: defaults, hotkeyRegistrar: registrar)
        environment.updateApplications([application])
        try environment.setApplicationConfiguration(alias: "", hotkey: hotkey, for: id)
        #expect(registrar.active[id.rawValue] == hotkey)
        #expect(environment.aliasStore.aliases[id] == nil)

        let restoredRegistrar = RecordingHotkeyRegistrar()
        let restored = AppEnvironment(defaults: defaults, hotkeyRegistrar: restoredRegistrar)
        restored.updateApplications([application])
        #expect(restored.commandHotkey(for: id) == hotkey)
        #expect(restoredRegistrar.active[id.rawValue] == hotkey)
        restored.updateApplications([])
        #expect(restoredRegistrar.active[id.rawValue] == nil)
        #expect(restored.commandHotkey(for: id) == hotkey)
        #expect(restored.commandShortcutTargets.contains { $0.id == id })
        restored.updateApplications([application])
        #expect(restoredRegistrar.active[id.rawValue] == hotkey)
        try restored.setApplicationConfiguration(alias: "", hotkey: nil, for: id)
        #expect(restoredRegistrar.active[id.rawValue] == nil)
        #expect(HotkeyConfigurationStore(defaults: defaults).applicationHotkeys().isEmpty)
    }

    @Test
    func applicationConfigurationFailuresPreserveBothSettings() throws {
        let suiteName = "HotkeyConfigurationTests.applicationRollback.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        let application = ApplicationInfo(id: "com.example.alias-test", name: "Test Application",
            bundleIdentifier: "com.example.alias-test", url: URL(filePath: "/Applications/AliasTest.app"))
        let id = ApplicationCommands.id(for: application)
        let registrar = RecordingHotkeyRegistrar()
        let environment = AppEnvironment(defaults: defaults, hotkeyRegistrar: registrar)
        environment.updateApplications([application])
        let old = Hotkey(keyCode: 35, modifiers: HotkeyModifiers.control | HotkeyModifiers.option)
        let replacement = Hotkey(keyCode: 36, modifiers: HotkeyModifiers.control | HotkeyModifiers.option)
        try environment.setApplicationConfiguration(alias: "old", hotkey: old, for: id)
        registrar.rejectedHotkey = replacement
        #expect(throws: TestRegistrationError.self) {
            try environment.setApplicationConfiguration(alias: "new", hotkey: replacement, for: id)
        }
        #expect(throws: HotkeyConfigurationError.self) {
            try environment.setApplicationConfiguration(alias: "new", hotkey: environment.hotkeys.rootSearchHotkey, for: id)
        }
        try environment.aliasStore.set("taken", for: CommandID("other"))
        #expect(throws: CommandAliasStore.AliasError.self) {
            try environment.setApplicationConfiguration(alias: "taken", hotkey: nil, for: id)
        }
        #expect(environment.commandHotkey(for: id) == old)
        #expect(registrar.active[id.rawValue] == old)
        #expect(environment.aliasStore.aliases[id] == "old")
        #expect(HotkeyConfigurationStore(defaults: defaults).applicationHotkeys()[id] == old)
        #expect(CommandAliasStore(defaults: defaults).aliases[id] == "old")
    }

}

@MainActor
private final class FailingHotkeyRegistrar: HotkeyRegistering {
    var shouldFail = false
    var replacements = 0

    func replace(ids: Set<String>, with requests: [HotkeyRegistrationRequest]) throws {
        replacements += 1
        if shouldFail { throw TestRegistrationError.failed }
    }

    func setSuspended(_ isSuspended: Bool) throws {}
    func unregisterAll() {}
    func unregister(id: String) {}
}

private enum TestRegistrationError: LocalizedError {
    case failed
    case rejected(String)

    var errorDescription: String? {
        switch self {
        case .failed: "Registration failed."
        case .rejected(let title): "Registration failed for \(title)."
        }
    }
}

@MainActor
private final class RecordingHotkeyRegistrar: HotkeyRegistering {
    var rejectedHotkey: Hotkey?
    var failNextResume = false
    private(set) var isSuspended = false
    private var desired: [String: Hotkey] = [:]
    private(set) var active: [String: Hotkey] = [:]

    func replace(ids: Set<String>, with requests: [HotkeyRegistrationRequest]) throws {
        var replacement = desired
        for id in ids { replacement[id] = nil }
        for request in requests { replacement[request.id] = request.hotkey }
        if !isSuspended {
            if let rejected = requests.first(where: { $0.hotkey == rejectedHotkey }) {
                throw TestRegistrationError.rejected(rejected.label)
            }
            active = replacement
        }
        desired = replacement
    }

    func setSuspended(_ suspended: Bool) throws {
        guard suspended != isSuspended else { return }
        if suspended {
            active = [:]
            isSuspended = true
        } else {
            if failNextResume {
                failNextResume = false
                throw TestRegistrationError.failed
            }
            guard !desired.values.contains(where: { $0 == rejectedHotkey }) else {
                throw TestRegistrationError.failed
            }
            active = desired
            isSuspended = false
        }
    }

    func unregisterAll() {
        desired = [:]
        active = [:]
        isSuspended = false
    }

    func unregister(id: String) {
        desired[id] = nil
        active[id] = nil
    }
}
