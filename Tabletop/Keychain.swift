import Foundation
import Security
import TabletopKit

/// This device's Keychain, one account per connection (see `Credentials.account(for:)`).
/// Items are this-device-only: a credential never leaves the device.
struct Keychain: SecretStore {
    #if DEBUG
    /// A demo run shows made-up connections with real Remove buttons, so it never sees the real tokens.
    private static let service = UserDefaults.isDemoRun ? "be.csworkx.tabletop.demo" : "be.csworkx.tabletop"
    #else
    private static let service = "be.csworkx.tabletop"
    #endif

    static let credentials = Credentials(store: Keychain())

    func secret(account: String) -> String? {
        var query = Self.base(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func setSecret(_ secret: String?, account: String) {
        SecItemDelete(Self.base(account) as CFDictionary)
        guard let secret, !secret.isEmpty else { return }
        var item = Self.base(account)
        item[kSecValueData as String] = Data(secret.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }

    private static func base(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
