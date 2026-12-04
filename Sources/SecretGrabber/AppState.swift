import AppKit
import SecretGrabberCore

/// Settings and app state. Saves only identifiers, labels, order and settings; never secret values.
@MainActor
final class AppState: ObservableObject {
    private enum Key {
        static let nameFilter = "nameFilter"
        static let clearDelay = "clearDelaySeconds"
        static let chosenItems = "chosenItems"
    }

    private let defaults = UserDefaults.standard
    private let clipboard = Clipboard()

    @Published var nameFilter: String {
        didSet { defaults.set(nameFilter, forKey: Key.nameFilter) }
    }

    @Published var clearDelaySeconds: Int {
        didSet { defaults.set(clearDelaySeconds, forKey: Key.clearDelay) }
    }

    /// Chosen items in menu order.
    @Published var chosenItems: [ChosenItem] {
        didSet { saveChosenItems() }
    }

    /// Login keychain items (attributes only), refreshed on demand.
    @Published private(set) var keychainItems: [KeychainItemInfo] = []
    @Published private(set) var listError: String?

    init() {
        nameFilter = defaults.string(forKey: Key.nameFilter) ?? ""
        let delay = defaults.integer(forKey: Key.clearDelay)
        clearDelaySeconds = delay > 0 ? delay : 30
        if let data = defaults.data(forKey: Key.chosenItems),
           let items = try? JSONDecoder().decode([ChosenItem].self, from: data) {
            chosenItems = items
        } else {
            chosenItems = []
        }
    }

    // MARK: Filtering

    func matchesFilter(_ ref: KeychainItemRef) -> Bool {
        NameFilter.matches(service: ref.service, filter: nameFilter)
    }

    /// Chosen items shown in the menu: those that still match the name filter.
    var menuItems: [ChosenItem] {
        chosenItems.filter { matchesFilter($0.ref) }
    }

    /// Keychain items offered for selection: those that match the name filter.
    var filteredKeychainItems: [KeychainItemInfo] {
        keychainItems.filter { matchesFilter($0.ref) }
    }

    // MARK: Selection

    func isChosen(_ ref: KeychainItemRef) -> Bool {
        chosenItems.contains { $0.ref == ref }
    }

    func setChosen(_ ref: KeychainItemRef, _ chosen: Bool) {
        if chosen {
            guard !isChosen(ref) else { return }
            chosenItems.append(ChosenItem(ref: ref, label: ref.service))
        } else {
            chosenItems.removeAll { $0.ref == ref }
        }
    }

    func moveChosen(fromOffsets source: IndexSet, toOffset destination: Int) {
        chosenItems.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: Keychain

    func refreshKeychainItems() {
        do {
            keychainItems = try KeychainReader.listItems()
            listError = nil
        } catch {
            keychainItems = []
            listError = error.message ?? "The keychain could not be listed."
        }
    }

    func copy(_ item: ChosenItem) {
        let ref = item.ref
        let delay = clearDelaySeconds
        // Reading can block while macOS shows its keychain access prompt.
        Task.detached(priority: .userInitiated) {
            let result = Result { () throws(KeychainReader.ReadError) -> String in
                try KeychainReader.readSecret(ref)
            }
            await MainActor.run {
                switch result {
                case .success(let value):
                    self.clipboard.copy(value, clearAfter: delay)
                case .failure(let error):
                    if let message = error.message {
                        Self.showError(message, for: item.label)
                    }
                }
            }
        }
    }

    private func saveChosenItems() {
        if let data = try? JSONEncoder().encode(chosenItems) {
            defaults.set(data, forKey: Key.chosenItems)
        }
    }

    private static func showError(_ message: String, for label: String) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Could not copy “\(label)”"
        alert.informativeText = message
        alert.runModal()
    }
}
