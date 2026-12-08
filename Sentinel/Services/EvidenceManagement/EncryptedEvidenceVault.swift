import CryptoKit
import Foundation
import Security

protocol EvidenceVaultProviding: Sendable {
    func store(_ data: Data, mediaType: EvidenceRecord.MediaType, sessionID: UUID?, roomLabel: String?) async throws -> EvidenceRecord
    func retrieve(_ record: EvidenceRecord) async throws -> Data
    func verify(_ record: EvidenceRecord) async throws -> Bool
    func delete(_ record: EvidenceRecord) async throws
}

actor EncryptedEvidenceVault: EvidenceVaultProviding {
    private let fileManager: FileManager
    private let keyStore: KeyStoring
    private let directoryName = "EvidenceVault-v1"

    init(fileManager: FileManager = .default, keyStore: KeyStoring = KeychainKeyStore()) {
        self.fileManager = fileManager
        self.keyStore = keyStore
    }

    func store(
        _ data: Data,
        mediaType: EvidenceRecord.MediaType,
        sessionID: UUID?,
        roomLabel: String?
    ) async throws -> EvidenceRecord {
        guard data.count <= 100 * 1_024 * 1_024 else { throw SentinelError.storageFailure }
        do {
            let key = try keyStore.loadOrCreateKey()
            let sealed = try AES.GCM.seal(data, using: key)
            guard let combined = sealed.combined else { throw SentinelError.encryptionFailure }
            let id = UUID()
            let fileName = "\(id.uuidString).sentinel"
            let directory = try vaultDirectory()
            let destination = directory.appendingPathComponent(fileName, isDirectory: false)
            try combined.write(to: destination, options: [.atomic, .completeFileProtection])
            return EvidenceRecord(
                id: id,
                originalCaptureDate: .now,
                createdAt: .now,
                mediaType: mediaType,
                encryptedFileName: fileName,
                originalSHA256: SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined(),
                scanSessionID: sessionID,
                roomLabel: roomLabel,
                notes: "",
                modificationHistory: []
            )
        } catch let error as SentinelError {
            throw error
        } catch {
            throw SentinelError.encryptionFailure
        }
    }

    func retrieve(_ record: EvidenceRecord) async throws -> Data {
        do {
            let encrypted = try Data(contentsOf: try vaultDirectory().appendingPathComponent(record.encryptedFileName))
            let box = try AES.GCM.SealedBox(combined: encrypted)
            return try AES.GCM.open(box, using: keyStore.loadOrCreateKey())
        } catch {
            throw SentinelError.encryptionFailure
        }
    }

    func verify(_ record: EvidenceRecord) async throws -> Bool {
        let data = try await retrieve(record)
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        return digest == record.originalSHA256
    }

    func delete(_ record: EvidenceRecord) async throws {
        let url = try vaultDirectory().appendingPathComponent(record.encryptedFileName)
        guard fileManager.fileExists(atPath: url.path) else { return }
        try fileManager.removeItem(at: url)
    }

    private func vaultDirectory() throws -> URL {
        guard let root = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            throw SentinelError.storageFailure
        }
        let directory = root.appendingPathComponent(directoryName, isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try fileManager.createDirectory(
                at: directory,
                withIntermediateDirectories: true,
                attributes: [.protectionKey: FileProtectionType.complete]
            )
        }
        return directory
    }
}

protocol KeyStoring: Sendable {
    func loadOrCreateKey() throws -> SymmetricKey
}

struct KeychainKeyStore: KeyStoring {
    private let account = "org.sentinelprivacy.evidence-key.v1"

    func loadOrCreateKey() throws -> SymmetricKey {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess, let data = result as? Data {
            return SymmetricKey(data: data)
        }
        guard status == errSecItemNotFound else { throw SentinelError.encryptionFailure }

        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        let insert: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        guard SecItemAdd(insert as CFDictionary, nil) == errSecSuccess else {
            throw SentinelError.encryptionFailure
        }
        return key
    }
}
