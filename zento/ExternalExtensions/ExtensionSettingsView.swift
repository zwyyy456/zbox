import SwiftUI

struct ExtensionSettingsView: View {
    @Bindable var manager: ExtensionManager
    @State private var editing: ExtensionInstallation?
    @State private var removing: ExtensionInstallation?
    @State private var deleteData = false
    @State private var approvedNewCapabilities: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Extensions run as your user and can access files and the network. Install only code you trust.")
                .font(.caption).foregroundStyle(.secondary)
            List(manager.items) { item in
                HStack {
                    Toggle(isOn: Binding(get: { item.enabled }, set: { enabled in Task { await manager.setEnabled(item, enabled) } })) {
                        VStack(alignment: .leading) {
                            Text(item.manifest.name)
                            Text("\(item.id) · \(item.manifest.version)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Settings…") { editing = item }
                    Button("Uninstall") { deleteData = false; removing = item }
                }
            }
            .overlay {
                if manager.items.isEmpty && !manager.busy && !manager.loadFailed {
                    ContentUnavailableView("No Extensions Installed", systemImage: "puzzlepiece.extension",
                                           description: Text("Import a trusted extension package to add commands to Zento."))
                }
            }
            HStack {
                Button("Import Package…", action: choosePackage)
                    .buttonStyle(.borderedProminent)
                if manager.busy { ProgressView().controlSize(.small) }
            }
            if let error = manager.error { SettingsErrorView(message: error) }
        }
        .padding(20).disabled(manager.busy || manager.loadFailed)
        .sheet(item: Binding(get: { manager.candidate }, set: { _ in })) { item in
            VStack(alignment: .leading, spacing: 12) {
                Text(item.manifest.name).font(.title2)
                Text("\(item.id) · \(item.manifest.version)")
                Text(item.source).font(.caption).textSelection(.enabled)
                Text(item.manifest.commands.map(\.name).joined(separator: ", "))
                if let previous = manager.items.first(where: { $0.id == item.id }) {
                    Text("Your existing permission choices will be kept.")
                    let added = item.newCapabilities(since: previous)
                    if !added.isEmpty {
                        Text("Allow new host capabilities").font(.headline)
                        ForEach(added, id: \.self) { capability in
                            Toggle(ExtensionManifest.capabilityLabel(capability), isOn: Binding(
                                get: { approvedNewCapabilities.contains(capability) },
                                set: { allow in
                                    if allow { approvedNewCapabilities.insert(capability) }
                                    else { approvedNewCapabilities.remove(capability) }
                                }
                            ))
                        }
                    }
                } else {
                    Text("Requested host capabilities: \(item.grants.map(ExtensionManifest.capabilityLabel).joined(separator: ", "))")
                }
                Text("Installing trusts this code. Replacing an installed extension stops its current session and preserves settings.")
                if let error = manager.error { SettingsErrorView(message: error) }
                HStack {
                    Button("Cancel") { Task { await manager.discardCandidate() } }
                    Spacer()
                    Button("Trust and Install") {
                        Task { await manager.install(approvedNewCapabilities: approvedNewCapabilities) }
                    }.keyboardShortcut(.defaultAction)
                }.disabled(manager.busy)
            }.padding(24).frame(width: 520).interactiveDismissDisabled()
        }
        .sheet(item: $editing) { item in ExtensionPreferencesView(item: item, manager: manager) }
        .sheet(item: $removing) { item in
            VStack(alignment: .leading, spacing: 16) {
                Text("Uninstall \(item.manifest.name)?").font(.headline)
                Text("This stops the current session and removes its commands and shortcuts.")
                Toggle("Delete extension data and credentials", isOn: $deleteData)
                HStack {
                    Button("Cancel") { removing = nil }
                    Spacer()
                    Button("Uninstall", role: .destructive) {
                        Task { await manager.uninstall(item, deleteData: deleteData); removing = nil }
                    }
                }
            }.padding(24).frame(width: 480)
        }
    }

    private func choosePackage() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true; panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            approvedNewCapabilities = []
            Task { await manager.prepare(url) }
        }
    }
}
