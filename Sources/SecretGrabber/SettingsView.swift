import SwiftUI
import SecretGrabberCore

struct SettingsView: View {
    static let windowID = "settings"

    @ObservedObject var state: AppState
    @State private var search = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Form {
                TextField("Name filter:", text: $state.nameFilter, prompt: Text("Item name contains…"))
                Stepper(value: $state.clearDelaySeconds, in: 5...600, step: 5) {
                    Text("Clear clipboard after \(state.clearDelaySeconds) seconds")
                }
            }

            HStack(alignment: .top, spacing: 16) {
                availableColumn
                chosenColumn
            }
        }
        .padding(20)
        .frame(minWidth: 760, minHeight: 460)
        .onAppear { state.refreshKeychainItems() }
    }

    // MARK: Keychain items matching the name filter

    private var searchedItems: [KeychainItemInfo] {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return state.filteredKeychainItems }
        return state.filteredKeychainItems.filter {
            $0.ref.service.localizedCaseInsensitiveContains(term)
                || $0.ref.account.localizedCaseInsensitiveContains(term)
        }
    }

    private var availableColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Login keychain items").font(.headline)
                Spacer()
                Button("Refresh") { state.refreshKeychainItems() }
            }
            TextField("Search", text: $search, prompt: Text("Search the filtered list"))
                .textFieldStyle(.roundedBorder)

            if let error = state.listError {
                Text(error).foregroundStyle(.red)
            }

            List(searchedItems) { item in
                Toggle(isOn: Binding(
                    get: { state.isChosen(item.ref) },
                    set: { state.setChosen(item.ref, $0) }
                )) {
                    ItemNameView(ref: item.ref)
                }
                .toggleStyle(.checkbox)
            }
            .overlay {
                if searchedItems.isEmpty && state.listError == nil {
                    Text("No matching items").foregroundStyle(.secondary)
                }
            }
        }
        .frame(minWidth: 340)
    }

    // MARK: Chosen items, in menu order

    private var chosenColumn: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Menu items (drag to reorder)").font(.headline)

            List {
                ForEach($state.chosenItems) { $item in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            TextField("Label", text: $item.label)
                                .textFieldStyle(.roundedBorder)
                            Button {
                                state.setChosen(item.ref, false)
                            } label: {
                                Image(systemName: "minus.circle")
                            }
                            .buttonStyle(.borderless)
                            .help("Remove from menu")
                        }
                        ItemNameView(ref: item.ref)
                            .font(.caption)
                        if !state.matchesFilter(item.ref) {
                            Text("Hidden from menu: does not match the name filter")
                                .font(.caption)
                                .foregroundStyle(.orange)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onMove(perform: state.moveChosen)
            }
            .overlay {
                if state.chosenItems.isEmpty {
                    Text("Tick items on the left to add them").foregroundStyle(.secondary)
                }
            }
        }
        .frame(minWidth: 340)
    }
}

/// Item name and account. Never shows the secret value.
private struct ItemNameView: View {
    let ref: KeychainItemRef

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(ref.service)
            if !ref.account.isEmpty {
                Text(ref.account).foregroundStyle(.secondary)
            }
        }
    }
}
