import SwiftUI
import UIKit
import QuickLook
import UniformTypeIdentifiers

/* 云盘：照网页 drive.html —— 「🎁 使用分享码」「＋ 上传文件」、
   「共 N 个文件，占用 X」、每个文件带公共标记与自己那份分享码、打开/下载/删除。 */
struct DriveView: View {
    @EnvironmentObject private var app: AppState

    @State private var showPicker = false
    @State private var showRedeem = false
    @State private var uploadingName = ""
    @State private var rendering = false
    @State private var toast = ""
    @State private var toastBad = false
    @State private var previewItem: PreviewItem?
    @State private var confirmDelete: DriveFile?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    header
                    if rendering {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text(uploadingName.isEmpty ? "上传中…" : "正在上传 \(uploadingName)…")
                                .font(.system(size: 12)).foregroundStyle(Theme.muted)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                    }
                    fileList
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
            .pageBackground()
            .navigationBarTitleDisplayMode(.inline)
            .refreshable { await app.sync(force: true) }
            .fileImporter(isPresented: $showPicker, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls): Task { await upload(urls) }
                case .failure(let error): say(error.localizedDescription, bad: true)
                }
            }
            .sheet(isPresented: $showRedeem) {
                RedeemSheet(mode: "YP") { ok, message in say(message, bad: !ok) }
            }
            .sheet(item: $previewItem) { item in
                QuickLookView(url: item.url)
                    .ignoresSafeArea()
            }
            .confirmationDialog("删除这个文件？", isPresented: Binding(
                get: { confirmDelete != nil },
                set: { if !$0 { confirmDelete = nil } }
            ), titleVisibility: Visibility.visible) {
                Button("删除", role: .destructive) {
                    if let file = confirmDelete { Task { await remove(file) } }
                }
                Button("取消", role: .cancel) { confirmDelete = nil }
            }
            .overlay(alignment: .bottom) {
                if !toast.isEmpty {
                    Text(toast)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(toastBad ? Theme.danger : Theme.primary, in: Capsule())
                        .padding(.bottom, 24)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { toast = "" }
                        }
                }
            }
        }
    }

    // MARK: - 头

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("云盘").font(.system(size: 22, weight: .bold)).foregroundStyle(Theme.text)
                Text(app.driveFiles.isEmpty
                     ? "文件存在自己电脑上，随时能打开看"
                     : "共 \(app.driveFiles.count) 个文件，占用 \(byteText(app.driveTotal))")
                    .font(.system(size: 13)).foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Button { showRedeem = true } label: {
                        PillLabel(title: "使用分享码", icon: "gift", small: true)
                    }
                    .buttonStyle(.plain)

                    Button { showPicker = true } label: {
                        PillLabel(title: "上传文件", icon: "plus", prominent: true, small: true)
                    }
                    .buttonStyle(.plain)
                    .disabled(rendering)
                }
                .padding(.vertical, 2)
            }
        }
        .padding(.top, 6)
    }

    // MARK: - 文件

    private var fileList: some View {
        VStack(spacing: 10) {
            if app.driveFiles.isEmpty {
                GlassCard {
                    VStack(spacing: 8) {
                        LineIcon(glyph: .cloud, size: 32, tint: Theme.muted, lineWidth: 1.6)
                        Text(app.syncing ? "正在同步…" : "还没有文件，点上面「上传文件」")
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            }

            ForEach(app.driveFiles) { file in
                GlassCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 10) {
                            LineIcon(glyph: icon(for: file.ext), size: 19, tint: Theme.primaryDark, lineWidth: 1.6)
                                .frame(width: 36, height: 36)
                                .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 6) {
                                    Text(file.name)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Theme.text)
                                        .lineLimit(1)
                                    if file.shared {
                                        TagChip(text: "公共", tint: Theme.accent, bg: Theme.accentSoft)
                                    }
                                    if file.mine && !file.code.isEmpty {
                                        Button {
                                            UIPasteboard.general.string = file.code
                                            say("分享码 \(file.code) 已复制", bad: false)
                                        } label: {
                                            TagChip(text: file.code, tint: Theme.primaryDark, bg: Theme.primarySoft)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                Text("\(byteText(file.size)) · \(dateText(file.createdAt))"
                                     + (file.shared && !file.mine ? " · 来自 \(file.owner)" : "")
                                     + (file.from.isEmpty ? "" : " · @\(file.from) 分享"))
                                    .font(.system(size: 11)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                        }

                        HStack(spacing: 8) {
                            Button { Task { await open(file) } } label: {
                                PillLabel(title: "打开", prominent: true, small: true)
                            }
                            .buttonStyle(.plain)
                            Button { Task { await save(file) } } label: {
                                PillLabel(title: "下载", small: true)
                            }
                            .buttonStyle(.plain)
                            if file.mine {
                                Button { confirmDelete = file } label: {
                                    PillLabel(title: "删除", small: true, danger: true)
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer()
                        }
                    }
                }
            }
        }
    }

    // MARK: - 动作

    private func upload(_ urls: [URL]) async {
        guard !urls.isEmpty else { return }
        rendering = true
        defer { rendering = false }
        var ok = 0
        for url in urls {
            uploadingName = url.lastPathComponent
            do {
                try await app.api.uploadDrive(name: url.lastPathComponent, fileURL: url)
                ok += 1
            } catch {
                say("\(url.lastPathComponent) 上传失败：\(error.localizedDescription)", bad: true)
            }
        }
        uploadingName = ""
        if ok > 0 {
            await app.sync(force: true)
            say("已上传 \(ok) 个文件", bad: false)
        }
    }

    private func open(_ file: DriveFile) async {
        do {
            let url = try await app.api.downloadDrive(id: file.id, to: StudyFiles.downloads, filename: file.name)
            previewItem = PreviewItem(url: url)
        } catch {
            say(error.localizedDescription, bad: true)
        }
    }

    private func save(_ file: DriveFile) async {
        do {
            let url = try await app.api.downloadDrive(id: file.id, to: StudyFiles.downloads, filename: file.name)
            say("已存到「文件 App → 学习比较通 → downloads」", bad: false)
            previewItem = PreviewItem(url: url)
        } catch {
            say(error.localizedDescription, bad: true)
        }
    }

    private func remove(_ file: DriveFile) async {
        confirmDelete = nil
        do {
            try await app.api.deleteDrive(id: file.id)
            await app.sync(force: true)
            say("已删除", bad: false)
        } catch {
            say(error.localizedDescription, bad: true)
        }
    }

    private func say(_ text: String, bad: Bool) {
        toastBad = bad
        toast = text
    }

    // MARK: - 小工具函数

    private func icon(for ext: String) -> Glyph {
        switch ext.lowercased() {
        case ".pdf": return .pdf
        case ".doc", ".docx": return .doc
        case ".ppt", ".pptx", ".key": return .slide
        case ".xls", ".xlsx", ".csv": return .sheet
        case ".json", ".html", ".htm", ".xml", ".js", ".css": return .code
        case ".txt", ".md": return .text
        case ".png", ".jpg", ".jpeg", ".gif", ".webp", ".svg": return .image
        case ".mp4", ".mov", ".mkv": return .video
        case ".mp3", ".m4a", ".wav", ".flac": return .audio
        case ".zip", ".7z", ".rar", ".tar", ".gz": return .zip
        default: return .file
        }
    }

    private func byteText(_ bytes: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }

    private func dateText(_ ms: Int) -> String {
        guard ms > 0 else { return "" }
        let date = Date(timeIntervalSince1970: TimeInterval(ms) / 1000)
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: date)
    }
}

/* 预览用的包装：URL 本身不是 Identifiable，套一层方便 sheet(item:) 驱动 */
struct PreviewItem: Identifiable {
    let id = UUID()
    let url: URL
}

struct QuickLookView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(url: url) }

    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(url: URL) { self.url = url }

        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            url as NSURL
        }
    }
}
