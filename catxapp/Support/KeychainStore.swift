import Foundation
import Security

/// Small Keychain wrapper for values that should survive app delete/reinstall on the same device.
enum KeychainStore {
    private static let service = "quantumficial.catxapp.freelookup"

    static func string(forKey key: String) -> String? {
        guard let data = data(forKey: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func set(_ value: String, forKey key: String) {
        guard let data = value.data(using: .utf8) else { return }
        set(data, forKey: key)
    }

    static func double(forKey key: String) -> Double? {
        guard let raw = string(forKey: key), let value = Double(raw) else { return nil }
        return value
    }

    static func set(_ value: Double, forKey key: String) {
        set(String(value), forKey: key)
    }

    static func int(forKey key: String) -> Int? {
        guard let raw = string(forKey: key), let value = Int(raw) else { return nil }
        return value
    }

    static func set(_ value: Int, forKey key: String) {
        set(String(value), forKey: key)
    }

    static func bool(forKey key: String) -> Bool? {
        guard let raw = string(forKey: key) else { return nil }
        return raw == "1" || raw.lowercased() == "true"
    }

    static func set(_ value: Bool, forKey key: String) {
        set(value ? "1" : "0", forKey: key)
    }

    private static func data(forKey key: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess else { return nil }
        return item as? Data
    }

    private static func set(_ data: Data, forKey key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecItemNotFound {
            var addQuery = query
            addQuery.merge(attributes) { _, new in new }
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }
}
