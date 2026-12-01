import Foundation

struct VaultItem: Codable, Identifiable, Hashable {

    enum Kind: String, Codable {
        case image
        case video
    }

    let id: UUID
    var fileName: String
    var kind: Kind
    var createdAt: Date
    var byteSize: Int
    var duration: Double?
}

enum VaultError: LocalizedError {
    case cryptoFailed
    case unsupportedMedia
    case notFound

    var errorDescription: String? {
        switch self {
        case .cryptoFailed: return "加解密失败"
        case .unsupportedMedia: return "暂不支持这种格式"
        case .notFound: return "文件已丢失"
        }
    }
}
