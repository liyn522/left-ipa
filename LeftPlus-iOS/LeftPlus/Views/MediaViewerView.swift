import SwiftUI
import AVKit

struct MediaViewerView: View {

    let item: VaultItem
    @ObservedObject var store: VaultStore

    @Environment(\.dismiss) private var dismiss
    @State private var image: UIImage?
    @State private var videoURL: URL?
    @State private var shareURL: URL?
    @State private var alertText: String?

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if item.kind == .video {
                    if let videoURL {
                        VideoPlayer(player: AVPlayer(url: videoURL))
                            .ignoresSafeArea()
                    } else {
                        ProgressView().tint(.white)
                    }
                } else {
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                    } else {
                        ProgressView().tint(.white)
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        prepareShare()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        store.delete(item)
                        dismiss()
                    } label: {
                        Image(systemName: "trash")
                    }
                }
            }
            .task {
                load()
            }
            .onDisappear {
                if let videoURL { try? FileManager.default.removeItem(at: videoURL) }
            }
            .sheet(isPresented: Binding(
                get: { shareURL != nil },
                set: { if !$0 { shareURL = nil } }
            )) {
                if let shareURL {
                    ActivityView(items: [shareURL])
                }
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

    private func load() {
        do {
            if item.kind == .video {
                videoURL = try store.exportURL(for: item)
            } else {
                image = UIImage(data: try store.decryptedData(for: item))
            }
        } catch {
            alertText = error.localizedDescription
        }
    }

    private func prepareShare() {
        do {
            shareURL = try store.exportURL(for: item)
        } catch {
            alertText = error.localizedDescription
        }
    }
}
