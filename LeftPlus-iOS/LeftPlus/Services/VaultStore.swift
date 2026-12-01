import Foundation
import UIKit
import AVFoundation
import Combine

final class VaultStore: ObservableObject {

    @Published private(set) var items: [VaultItem] = []

    private var thumbCache: [UUID: UIImage] = [:]
    private let fm = FileManager.default

    private var rootDir: URL {
        let base = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Vault", isDirectory: true)
        if !fm.fileExists(atPath: dir.path) {
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    private var indexURL: URL { rootDir.appendingPathComponent("index.json") }

    init() {
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([VaultItem].self, from: data) else {
            return
        }
        items = list.sorted { $0.createdAt > $1.createdAt }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    private func fileURL(_ name: String) -> URL {
        rootDir.appendingPathComponent(name + ".enc")
    }

    // MARK: - 导入

    func importImage(_ data: Data) throws {
        guard let image = UIImage(data: data) else { throw VaultError.unsupportedMedia }

        let id = UUID()
        let name = id.uuidString

        let encrypted = try CryptoManager.encrypt(data)
        try encrypted.write(to: fileURL(name), options: .atomic)

        if let thumb = Self.thumbData(from: image) {
            let encryptedThumb = try CryptoManager.encrypt(thumb)
            try encryptedThumb.write(to: fileURL(name + "_t"), options: .atomic)
        }

        items.insert(
            VaultItem(id: id, fileName: name, kind: .image, createdAt: Date(), byteSize: data.count, duration: nil),
            at: 0
        )
        save()
    }

    func importVideo(at url: URL) throws {
        let data = try Data(contentsOf: url)

        let id = UUID()
        let name = id.uuidString
        let duration = Self.videoDuration(of: url)

        let encrypted = try CryptoManager.encrypt(data)
        try encrypted.write(to: fileURL(name), options: .atomic)

        if let thumb = Self.videoThumbData(of: url) {
            let encryptedThumb = try CryptoManager.encrypt(thumb)
            try encryptedThumb.write(to: fileURL(name + "_t"), options: .atomic)
        }

        items.insert(
            VaultItem(id: id, fileName: name, kind: .video, createdAt: Date(), byteSize: data.count, duration: duration),
            at: 0
        )
        save()
    }

    // MARK: - 读取

    func thumbnail(for item: VaultItem) -> UIImage? {
        if let cached = thumbCache[item.id] { return cached }
        guard let enc = try? Data(contentsOf: fileURL(item.fileName + "_t")),
              let data = try? CryptoManager.decrypt(enc),
              let image = UIImage(data: data) else {
            return nil
        }
        thumbCache[item.id] = image
        return image
    }

    func decryptedData(for item: VaultItem) throws -> Data {
        guard let enc = try? Data(contentsOf: fileURL(item.fileName)) else { throw VaultError.notFound }
        return try CryptoManager.decrypt(enc)
    }

    /// 解密到临时目录，用于播放/导出（调用方负责用完即删）
    func exportURL(for item: VaultItem) throws -> URL {
        let data = try decryptedData(for: item)
        let ext = item.kind == .video ? "mov" : "jpg"
        let url = fm.temporaryDirectory.appendingPathComponent(item.fileName + "." + ext)
        try data.write(to: url, options: .atomic)
        return url
    }

    func delete(_ item: VaultItem) {
        try? fm.removeItem(at: fileURL(item.fileName))
        try? fm.removeItem(at: fileURL(item.fileName + "_t"))
        thumbCache[item.id] = nil
        items.removeAll { $0.id == item.id }
        save()
    }

    var totalSize: Int {
        items.reduce(0) { $0 + $1.byteSize }
    }

    var imageCount: Int { items.filter { $0.kind == .image }.count }
    var videoCount: Int { items.filter { $0.kind == .video }.count }

    // MARK: - 缩略图

    private static func thumbData(from image: UIImage) -> Data? {
        let target = CGSize(width: 500, height: 500)
        if let thumb = image.preparingThumbnail(of: target) {
            return thumb.jpegData(compressionQuality: 0.75)
        }
        return image.jpegData(compressionQuality: 0.75)
    }

    private static func videoDuration(of url: URL) -> Double? {
        let asset = AVURLAsset(url: url)
        let seconds = CMTimeGetSeconds(asset.duration)
        return seconds.isFinite ? seconds : nil
    }

    private static func videoThumbData(of url: URL) -> Data? {
        let asset = AVURLAsset(url: url)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 500, height: 500)
        let time = CMTime(seconds: 0.5, preferredTimescale: 600)
        guard let cg = try? generator.copyCGImage(at: time, actualTime: nil) else { return nil }
        return UIImage(cgImage: cg).jpegData(compressionQuality: 0.75)
    }
}
