import Foundation
import Security
import SecretGrabberCore

/// Read-only access to application passwords in the login keychain.
/// This type must never add, update or delete keychain items.
enum KeychainReader {
    enum ReadError: Error {
        case cancelled
        case notFound
        case denied
        case locked
        case loginKeychainUnavailable
        case unexpected(OSStatus)

        /// Message to show the user, or nil when nothing should be shown.
        var message: String? {
            switch self {
            case .cancelled:
                return nil
            case .notFound:
                return "The keychain item was not found. It may have been renamed or deleted. Choose it again in Settings."
            case .denied:
                return "Access to the keychain item was denied."
            case .locked:
                return "The login keychain is locked or could not ask for permission. Unlock it and try again."
            case .loginKeychainUnavailable:
                return "The login keychain could not be opened."
            case .unexpected(let status):
                let text = SecCopyErrorMessageString(status, nil) as String? ?? "Unknown error"
                return "Keychain error \(status): \(text)"
            }
        }

        init(status: OSStatus) {
            switch status {
            case errSecUserCanceled: self = .cancelled
            case errSecItemNotFound: self = .notFound
            case errSecAuthFailed: self = .denied
            case errSecInteractionNotAllowed: self = .locked
            case errSecNoSuchKeychain: self = .loginKeychainUnavailable
            default: self = .unexpected(status)
            }
        }
    }

    /// Lists application passwords in the login keychain. Requests attributes only, never data.
    static func listItems() throws(ReadError) -> [KeychainItemInfo] {
        var query = try baseQuery()
        query[kSecMatchLimit] = kSecMatchLimitAll
        query[kSecReturnAttributes] = true

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return [] }
        guard status == errSecSuccess else { throw ReadError(status: status) }

        let rows = result as? [[CFString: Any]] ?? []
        let refs = rows.compactMap { row -> KeychainItemRef? in
            guard let service = row[kSecAttrService] as? String else { return nil }
            return KeychainItemRef(service: service, account: row[kSecAttrAccount] as? String ?? "")
        }
        return Set(refs)
            .sorted { ($0.service.localizedLowercase, $0.account) < ($1.service.localizedLowercase, $1.account) }
            .map(KeychainItemInfo.init)
    }

    /// Reads one secret. May block while macOS shows its keychain access prompt, so call it off the main thread.
    static func readSecret(_ ref: KeychainItemRef) throws(ReadError) -> String {
        var query = try baseQuery()
        query[kSecAttrService] = ref.service
        query[kSecAttrAccount] = ref.account
        query[kSecMatchLimit] = kSecMatchLimitOne
        query[kSecReturnData] = true

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else { throw ReadError(status: status) }
        guard let data = result as? Data, let value = String(data: data, encoding: .utf8) else {
            throw .unexpected(errSecDecode)
        }
        return value
    }

    /// Generic-password query limited to the login keychain (not the System keychain).
    /// Uses the file-based keychain; kSecUseDataProtectionKeychain is deliberately not set.
    private static func baseQuery() throws(ReadError) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecMatchSearchList: [try loginKeychain()],
        ]
    }

    private static func loginKeychain() throws(ReadError) -> SecKeychain {
        var keychain: SecKeychain?
        // Deprecated, but it is the only way to name the login keychain for a file-based query.
        let status = SecKeychainCopyDomainDefault(.user, &keychain)
        guard status == errSecSuccess, let keychain else { throw .loginKeychainUnavailable }
        return keychain
    }
}
