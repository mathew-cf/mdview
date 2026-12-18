import SwiftUI
import UniformTypeIdentifiers
import WebKit

@MainActor
class AppState: ObservableObject {
    @Published var fileURL: URL?
    @Published var markdownContent: String = ""
    @Published var fileName: String = "MDView"
    @Published var directoryURL: URL?
    @Published var markdownFiles: [URL] = []
    @Published var isQuickOpenVisible = false
    @Published var isFindVisible = false
    @Published var zoomLevel: Double = 1.0
    @Published var reloadToken: Int = 0

    weak var webView: WKWebView?

    private static let zoomStep = 0.1
    private static let minZoom = 0.5
    private static let maxZoom = 3.0

    private var fileWatcher: FileWatcher?

    func openFileOrDirectory() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.message = "Select a Markdown file or a directory"

        var types: [UTType] = []
        if let md = UTType(filenameExtension: "md") { types.append(md) }
        if let markdown = UTType(filenameExtension: "markdown") { types.append(markdown) }
        types.append(.plainText)
        panel.allowedContentTypes = types

        guard panel.runModal() == .OK, let url = panel.url else { return }

        var isDir: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir)

        if isDir.boolValue {
            loadDirectory(url)
        } else {
            loadFile(url)
        }
    }

    @discardableResult
    func openURL(_ url: URL) -> Bool {
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir) else { return false }

        if isDir.boolValue {
            loadDirectory(url)
        } else {
            loadFile(url)
        }
        return true
    }

    func loadFile(_ url: URL, changeDirectory: Bool = true) {
        fileURL = url
        fileName = url.lastPathComponent
        readFile()
        startWatching()

        if changeDirectory {
            let parentDir = url.deletingLastPathComponent()
            if directoryURL?.path != parentDir.path {
                directoryURL = parentDir
                markdownFiles = []
            }
        }
    }

    func loadDirectory(_ url: URL) {
        directoryURL = url
        markdownFiles = []
        let previous = fileWatcher
        fileWatcher = nil
        Task { await previous?.stop() }
        fileURL = nil
        markdownContent = ""
        fileName = url.lastPathComponent
        showQuickOpen()
    }

    func showQuickOpen() {
        if let dir = directoryURL {
            markdownFiles = DirectoryScanner.scan(dir)
        }
        withAnimation(.easeOut(duration: 0.15)) {
            isQuickOpenVisible = true
        }
    }

    func showFind() {
        withAnimation(.easeOut(duration: 0.15)) {
            isFindVisible = true
        }
    }

    func hideFind() {
        webView?.evaluateJavaScript("clearFind()") { _, _ in }
        withAnimation(.easeOut(duration: 0.12)) {
            isFindVisible = false
        }
    }

    func zoomIn() {
        zoomLevel = min(zoomLevel + Self.zoomStep, Self.maxZoom)
    }

    func zoomOut() {
        zoomLevel = max(zoomLevel - Self.zoomStep, Self.minZoom)
    }

    func resetZoom() {
        zoomLevel = 1.0
    }

    func reload() {
        readFile()
        reloadToken &+= 1
        if let watcher = fileWatcher {
            Task { [weak self] in
                if !(await watcher.isAttached) {
                    self?.startWatching()
                }
            }
        }
    }

    private func readFile() {
        guard let url = fileURL else { return }
        do {
            markdownContent = try String(contentsOf: url, encoding: .utf8)
        } catch {
            markdownContent = "> **Error reading file:** \(error.localizedDescription)"
        }
    }

    private func startWatching() {
        let previous = fileWatcher
        fileWatcher = nil
        Task { await previous?.stop() }
        guard let url = fileURL else { return }
        let watcher = FileWatcher(url: url) { [weak self] in
            Task { @MainActor [weak self] in
                self?.readFile()
            }
        }
        fileWatcher = watcher
        Task { await watcher.start() }
    }
}
