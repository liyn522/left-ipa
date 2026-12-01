import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct VaultHomeView: View {

    @ObservedObject var store: VaultStore
    @EnvironmentObject private var app: AppState

    @State private var pickerItems: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var showSettings = false
    @State private var importing = false
    @State private var detailItem: VaultItem?
    @State private var alertText: String?
    @State private var showWeibo = false

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: 104), spacing: 8)]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if store.items.isEmpty {
                    emptyState
                } else {
                    LazyVGrid(columns: columns, spacing: 8) {
                        ForEach(store.items) { item in
                            Button {
                                detailItem = item
                            } label: {
                                cell(for: item)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button {
                                    share(item)
                                } label: { Label("导出到…", systemImage: "square.and.arrow.up") }
                                Button(role: .destructive) {
                                    store.delete(item)
                                } label: { Label("删除", systemImage: "trash") }
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                }
            }
            .navigationTitle("Left+")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 14) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        Button {
                            showWeibo = true
                        } label: {
                            Image(systemName: "globe.asia.australia")
                        }
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showFileImporter = true
                    } label: {
                        Image(systemName: "folder.badge.plus")
                    }
                    PhotosPicker(
                        selection: $pickerItems,
                        maxSelectionCount: 20,
                        matching: .any(of: [.images, .videos])
                    ) {
                        Image(systemName: "plus")
                    }
                }
            }
            .overlay {
                if importing {
                    ProgressView("正在加密导入…")
                        .padding(20)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                }
            }
            .fullScreenCover(isPresented: $showWeibo) {
                WeiboSheetView()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(app)
            }
            .sheet(item: $detailItem) { item in
                MediaViewerView(item: item, store: store)
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.image, .movie],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    importFiles(urls)
                case .failure(let error):
                    alertText = error.localizedDescription
                }
            }
            .onChange(of: pickerItems) { items in
                guard !items.isEmpty else { return }
                Task { await importPicked(items) }
            }
            .alert("提示", isPresented: Binding(
                get: { alertText != nil },
                set: { if !$0 { alertText = nil } }
            )) {
                Button("好", role: .cancel) {}
            } message: {
                Text(alertText ?? "")
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.doc")
                .font(.system(size: 54, weight: .light))
                .foregroundStyle(.tint)
            Text("还没有内容")
                .font(.headline)
            Text("点右上角「+」从相册导入照片或视频，它们会被 AES-256 加密后存在 App 沙盒里")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 90)
    }

    private func cell(for item: VaultItem) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let thumb = store.thumbnail(for: item) {
                    Image(uiImage: thumb)
                        .resizable()
                        .scaledToFill()
                } else {
                    Rectangle().fill(Color(.secondarySystemBackground))
                        .overlay(Image(systemName: "photo").foregroundStyle(.secondary))
                }
            }
            .frame(width: 104, height: 104)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            if item.kind == .video {
                HStack(spacing: 3) {
                    Image(systemName: "play.fill").font(.system(size: 9))
                    Text(durationText(item.duration)).font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.black.opacity(0.55), in: Capsule())
                .padding(6)
            }
        }
    }

    private func durationText(_ seconds: Double?) -> String {
        guard let seconds, seconds > 0 else { return "0:00" }
        let total = Int(seconds.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    // MARK: - 导入

    private func importPicked(_ results: [PhotosPickerItem]) async {
        importing = true
        defer { importing = false; pickerItems = [] }

        for item in results {
            if let video = try? await item.loadTransferable(type: VideoFile.self) {
                do {
                    try store.importVideo(at: video.url)
                    try? FileManager.default.removeItem(at: video.url)
                } catch {
                    alertText = error.localizedDescription
                }
                continue
            }

            if let data = try? await item.loadTransferable(type: Data.self) {
                do {
                    try store.importImage(data)
                } catch {
                    alertText = error.localizedDescription
                }
            }
        }
    }

    private func importFiles(_ urls: [URL]) {
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }

            do {
                let data = try Data(contentsOf: url)
                if url.pathExtension.lowercased() == "mov" || url.pathExtension.lowercased() == "mp4" {
                    try store.importVideo(at: url)
                } else {
                    try store.importImage(data)
                }
            } catch {
                alertText = error.localizedDescription
            }
        }
    }

    private func share(_ item: VaultItem) {
        do {
            let url = try store.exportURL(for: item)
            let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let root = scene.keyWindow?.rootViewController {
                root.present(controller, animated: true)
            }
        } catch {
            alertText = error.localizedDescription
        }
    }
}

private extension UIWindowScene {
    var keyWindow: UIWindow? {
        windows.first { $0.isKeyWindow }
    }
}
