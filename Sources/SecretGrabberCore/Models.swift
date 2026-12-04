import Foundation

/// Identifies a keychain application password: item name (service) plus account.
public struct KeychainItemRef: Hashable, Codable, Sendable {
    public let service: String
    public let account: String

    public init(service: String, account: String) {
        self.service = service
        self.account = account
    }
}

/// An item found in the login keychain. Never holds the secret value.
public struct KeychainItemInfo: Identifiable, Hashable, Sendable {
    public let ref: KeychainItemRef
    public var id: KeychainItemRef { ref }

    public init(ref: KeychainItemRef) {
        self.ref = ref
    }
}

/// An item the user chose to show in the menu, with its friendly label.
public struct ChosenItem: Identifiable, Hashable, Codable, Sendable {
    public let ref: KeychainItemRef
    public var label: String
    public var id: KeychainItemRef { ref }

    public init(ref: KeychainItemRef, label: String) {
        self.ref = ref
        self.label = label
    }
}

public enum NameFilter {
    /// True when `service` contains `filter`, ignoring case. An empty (or blank) filter matches everything.
    public static func matches(service: String, filter: String) -> Bool {
        let trimmed = filter.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || service.localizedCaseInsensitiveContains(trimmed)
    }
}
