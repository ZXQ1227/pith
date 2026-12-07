import Foundation
import PithCore
import Security

struct APIKeyStore {
    enum Slot: String {
        case primary = "provider-api-key"
        case transcription = "transcription-api-key"
    }

    private let service = "app.pith.desktop"

    func read(slot: Slot = .primary) -> String? {
        var query = baseQuery(for: slot)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func save(_ key: String, slot: Slot = .primary) throws {
        let data = Data(key.utf8)
        let queryBase = baseQuery(for: slot)
        let updateStatus = SecItemUpdate(queryBase as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if updateStatus == errSecSuccess { return }
        guard updateStatus == errSecItemNotFound else {
            throw PithError.invalidConfiguration("无法更新 Keychain 中的 API Key（\(updateStatus)）。")
        }
        var query = queryBase
        query[kSecValueData as String] = data
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw PithError.invalidConfiguration("无法保存 API Key 到 Keychain（\(status)）。")
        }
    }

    func delete(slot: Slot = .primary) throws {
        let status = SecItemDelete(baseQuery(for: slot) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw PithError.invalidConfiguration("无法从 Keychain 删除 API Key（\(status)）。")
        }
    }

    private func baseQuery(for slot: Slot) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: slot.rawValue,
        ]
    }
}
