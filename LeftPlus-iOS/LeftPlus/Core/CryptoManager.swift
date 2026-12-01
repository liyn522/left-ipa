import Foundation
import CryptoKit

enum CryptoManager {

    private static var cachedKey: SymmetricKey?

    static var key: SymmetricKey {
        if let cachedKey { return cachedKey }

        if let data = Keychain.getData(Keychain.cryptoKeyAccount), data.count == 32 {
            let key = SymmetricKey(data: data)
            cachedKey = key
            return key
        }

        let fresh = SymmetricKey(size: .bits256)
        let raw = fresh.withUnsafeBytes { buffer -> Data in
            guard let base = buffer.baseAddress else { return Data() }
            return Data(bytes: base, count: buffer.count)
        }
        Keychain.setData(raw, for: Keychain.cryptoKeyAccount)
        cachedKey = fresh
        return fresh
    }

    static func encrypt(_ data: Data) throws -> Data {
        let sealed = try AES.GCM.seal(data, using: key)
        guard let combined = sealed.combined else { throw VaultError.cryptoFailed }
        return combined
    }

    static func decrypt(_ data: Data) throws -> Data {
        let box = try AES.GCM.SealedBox(combined: data)
        return try AES.GCM.open(box, using: key)
    }
}
