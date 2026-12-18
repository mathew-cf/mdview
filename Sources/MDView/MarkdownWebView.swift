import SwiftUI
import WebKit

struct MarkdownWebView: NSViewRepresentable {
    let markdown: String
    let fileURL: URL?
    let zoomLevel: Double
    var reloadToken: Int = 0
    weak var appState: AppState?

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private static let resourceBundle: Bundle? = {
        let moduleBundle = Bundle(for: Coordinator.self)
        let candidates = [
            Bundle.main.resourceURL?.appendingPathComponent("MDView_MDView.bundle"),
            Bundle.main.bundleURL.appendingPathComponent("MDView_MDView.bundle"),
            moduleBundle.resourceURL?.appendingPathComponent("MDView_MDView.bundle"),
            moduleBundle.bundleURL.appendingPathComponent("MDView_MDView.bundle"),
            moduleBundle.bundleURL.deletingLastPathComponent().appendingPathComponent("MDView_MDView.bundle"),
        ]
        for case let url? in candidates {
            if let bundle = Bundle(url: url) {
                return bundle
            }
        }
        return nil
    }()

    static let stageDir: URL = {
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent("mdview")
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        Log.debug("stageDir: \(dir.path)")
        Log.debug("resourceBundle: \(resourceBundle?.bundlePath ?? "nil")")

        let htmlFile = dir.appendingPathComponent("index.html")
        try? HTMLTemplate.html.write(to: htmlFile, atomically: true, encoding: .utf8)

        if let resourceDir = resourceBundle?.resourceURL {
            let nestedResources = resourceDir.appendingPathComponent("Resources")
            var isNestedDir: ObjCBool = false
            let sourceDir = (fm.fileExists(atPath: nestedResources.path, isDirectory: &isNestedDir) && isNestedDir.boolValue)
                ? nestedResources
                : resourceDir
            let contents = (try? fm.contentsOfDirectory(atPath: sourceDir.path)) ?? []
            Log.debug("resourceDir contents: \(contents)")
            for file in contents {
                let src = sourceDir.appendingPathComponent(file)
                let dst = dir.appendingPathComponent(file)
                try? fm.removeItem(at: dst)
                do {
                    try fm.copyItem(at: src, to: dst)
                    Log.debug("copied \(file)")
                } catch {
                    Log.debug("FAILED \(file): \(error)")
                }
            }
        } else {
            Log.debug("resourceURL is nil")
        }

        Log.debug("staged files: \((try? fm.contentsOfDirectory(atPath: dir.path)) ?? [])")

        return dir
    }()

    static func makeConfiguration(coordinator: Coordinator) -> WKWebViewConfiguration {
        let config = WKWebViewConfiguration()
        config.preferences.setValue(true, forKey: "developerExtrasEnabled")
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        config.userContentController.add(WeakScriptMessageHandler(coordinator), name: "linkClick")
        return config
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = Self.makeConfiguration(coordinator: context.coordinator)

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        webView.allowsMagnification = true
        webView.pageZoom = zoomLevel
        context.coordinator.webView = webView
        context.coordinator.appState = appState
        appState?.webView = webView

        let htmlFile = Self.stageDir.appendingPathComponent("index.html")
        webView.loadFileURL(htmlFile, allowingReadAccessTo: URL(fileURLWithPath: "/"))
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.update(markdown: markdown, fileURL: fileURL, reloadToken: reloadToken)
        if webView.pageZoom != zoomLevel {
            webView.pageZoom = zoomLevel
        }
    }

    private final class WeakScriptMessageHandler: NSObject, WKScriptMessageHandler {
        weak var target: (any WKScriptMessageHandler)?

        init(_ target: any WKScriptMessageHandler) {
            self.target = target
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            target?.userContentController(userContentController, didReceive: message)
        }
    }

    @MainActor
    class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        var webView: WKWebView?
        weak var appState: AppState?
        var openExternalURL: (URL) -> Void = { NSWorkspace.shared.open($0) }
        var onMissingTarget: () -> Void = { NSSound.beep() }
        private var markdown: String?
        private var fileURL: URL?
        private var renderedFileURL: URL?
        private var lastRenderedMarkdown: String?
        private var lastReloadToken: Int = 0
        /// Fragment from a clicked `other.md#section` link, applied when that file renders.
        private var pendingFragment: String?
        private(set) var isPageLoaded = false
        private(set) var completedRenderCount = 0
        private var assetWatcher: AssetWatcher?
        private var assetWatcherTask: Task<Void, Never>?

        deinit {
            let watcher = assetWatcher
            let task = assetWatcherTask
            Task {
                await task?.value
                await watcher?.stop()
            }
        }

        func stopWatchingAssets() async {
            let previousTask = assetWatcherTask
            let watcher = assetWatcher
            assetWatcher = nil
            let stopTask = Task {
                await previousTask?.value
                await watcher?.stop()
            }
            assetWatcherTask = stopTask
            await stopTask.value
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            isPageLoaded = true
            render()
        }

        func update(markdown: String, fileURL: URL?, reloadToken: Int = 0) {
            let changed = self.markdown != markdown
                || self.fileURL != fileURL
                || self.lastReloadToken != reloadToken
            self.markdown = markdown
            self.fileURL = fileURL
            self.lastReloadToken = reloadToken
            if isPageLoaded && (changed || lastRenderedMarkdown == nil) {
                render()
            }
        }

        private func render() {
            guard let webView = webView, let markdown = markdown else { return }
            let isNewFile = renderedFileURL != fileURL
            let fragment = isNewFile ? pendingFragment : nil
            if isNewFile {
                pendingFragment = nil
            }
            renderedFileURL = fileURL
            lastRenderedMarkdown = markdown

            let arguments: [String: Any] = [
                "text": markdown,
                "baseDir": fileURL?.deletingLastPathComponent().absoluteString ?? "",
                "resetScroll": isNewFile,
                "fragment": fragment ?? "",
            ]
            webView.callAsyncJavaScript(
                "return renderMarkdown(text, baseDir, resetScroll, fragment)",
                arguments: arguments,
                in: nil,
                in: .page
            ) { [weak self] result in
                guard let self else { return }
                switch result {
                case .success(let value):
                    let rawURLs = value as? [String] ?? []
                    let assetURLs = rawURLs.compactMap(URL.init(string:)).filter(\.isFileURL)
                    self.updateAssetWatcher(with: assetURLs)
                case .failure(let error):
                    Log.debug("JS error: \(error.localizedDescription)")
                    self.completedRenderCount &+= 1
                }
            }
        }

        private func updateAssetWatcher(with urls: [URL]) {
            let previousTask = assetWatcherTask
            if urls.isEmpty {
                let watcher = assetWatcher
                assetWatcher = nil
                assetWatcherTask = Task { [weak self] in
                    await previousTask?.value
                    await watcher?.stop()
                    self?.completedRenderCount &+= 1
                }
                return
            }
            let watcher: AssetWatcher
            if let existing = assetWatcher {
                watcher = existing
            } else {
                let created = AssetWatcher { [weak self] changedURLs in
                    Task { @MainActor [weak self] in
                        self?.reloadAssets(changedURLs)
                    }
                }
                assetWatcher = created
                watcher = created
            }
            assetWatcherTask = Task { [weak self] in
                await previousTask?.value
                await watcher.update(urls: urls)
                self?.completedRenderCount &+= 1
            }
        }

        func reloadAssets(_ urls: [URL]) {
            guard let webView = webView, isPageLoaded else { return }
            let urlStrings = urls.map { $0.standardizedFileURL.absoluteString }
            webView.callAsyncJavaScript(
                "return reloadAssets(urls)",
                arguments: ["urls": urlStrings],
                in: nil,
                in: .page
            ) { result in
                if case .failure(let error) = result {
                    Log.debug("JS reloadAssets error: \(error.localizedDescription)")
                }
            }
        }

        private func scroll(to fragment: String?) {
            guard let webView = webView else { return }
            let body = fragment.map { _ in "scrollToFragment(fragment, true)" }
                ?? "window.scrollTo({ top: 0, behavior: 'smooth' })"
            webView.callAsyncJavaScript(
                body,
                arguments: ["fragment": fragment ?? ""],
                in: nil,
                in: .page
            ) { _ in }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.name == "linkClick",
                  let href = message.body as? String,
                  let url = URL(string: href) else {
                return
            }
            handleLinkActivation(url)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void
        ) {
            guard navigationAction.navigationType == .linkActivated,
                  let url = navigationAction.request.url else {
                decisionHandler(.allow)
                return
            }
            decisionHandler(.cancel)
            handleLinkActivation(url)
        }

        func handleLinkActivation(_ url: URL) {
            let scheme = url.scheme?.lowercased() ?? ""
            if scheme == "javascript" || scheme == "vbscript" || scheme == "data" {
                return
            }
            let fragment = url.fragment(percentEncoded: false).flatMap { $0.isEmpty ? nil : $0 }
            if url.isFileURL, url.standardizedFileURL.path == webView?.url?.standardizedFileURL.path {
                scroll(to: fragment)
                return
            }

            // Local markdown file — open in MDView, honoring any `#fragment`.
            if url.isFileURL,
               DirectoryScanner.markdownExtensions.contains(url.pathExtension.lowercased()) {
                let target = URL(fileURLWithPath: url.path).standardizedFileURL
                if target.path == fileURL?.standardizedFileURL.path {
                    scroll(to: fragment)
                    return
                }
                guard FileManager.default.fileExists(atPath: target.path) else {
                    Log.debug("link target missing: \(target.path)")
                    onMissingTarget()
                    return
                }
                pendingFragment = fragment
                // Keep the quick-open root when following links within it.
                let root = appState?.directoryURL?.standardizedFileURL.path
                let isInsideRoot = root.map { target.path.hasPrefix($0.hasSuffix("/") ? $0 : $0 + "/") } ?? false
                appState?.loadFile(target, changeDirectory: !isInsideRoot)
                return
            }

            // Everything else — open in default browser/app.
            openExternalURL(url)
        }
    }
}
