import AppKit
import Foundation
import Testing
import WebKit
@testable import MDView

@MainActor
private final class WebViewHarness {
    let appState: AppState
    let coordinator: MarkdownWebView.Coordinator
    let webView: WKWebView
    let window: NSWindow
    var openedExternalURLs: [URL] = []
    var missingTargetCount = 0

    init(frame: NSRect = NSRect(x: 0, y: 0, width: 900, height: 700)) async throws {
        let app = NSApplication.shared
        app.setActivationPolicy(.prohibited)

        let appState = AppState()
        let coordinator = MarkdownWebView.Coordinator()
        let config = MarkdownWebView.makeConfiguration(coordinator: coordinator)
        let webView = WKWebView(frame: frame, configuration: config)

        webView.navigationDelegate = coordinator
        coordinator.webView = webView
        coordinator.appState = appState
        appState.webView = webView

        let window = NSWindow(
            contentRect: frame,
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = webView
        self.appState = appState
        self.coordinator = coordinator
        self.webView = webView
        self.window = window

        coordinator.openExternalURL = { [weak self] url in
            self?.openedExternalURLs.append(url)
        }
        coordinator.onMissingTarget = { [weak self] in
            self?.missingTargetCount += 1
        }

        let htmlFile = MarkdownWebView.stageDir.appendingPathComponent("index.html")
        webView.loadFileURL(htmlFile, allowingReadAccessTo: URL(fileURLWithPath: "/"))

        let loaded = await pollMain {
            guard coordinator.isPageLoaded else { return false }
            let ready = try? await webView.evaluateJavaScript("typeof window.renderMarkdown === 'function'") as? Bool
            return ready == true
        }
        guard loaded else {
            throw NSError(domain: "MDViewTests", code: 3, userInfo: [NSLocalizedDescriptionKey: "Timed out waiting for staged index.html to load"])
        }
    }

    func tearDown() async {
        await coordinator.stopWatchingAssets()
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "linkClick")
        webView.navigationDelegate = nil
        window.contentView = nil
        window.close()
    }

    func render(markdown: String, fileURL: URL, reloadToken: Int = 0) async {
        let before = coordinator.completedRenderCount
        appState.fileURL = fileURL
        appState.markdownContent = markdown
        coordinator.update(markdown: markdown, fileURL: fileURL, reloadToken: reloadToken)
        _ = await pollMain { self.coordinator.completedRenderCount > before }
    }

    func syncFromAppState() async {
        guard let url = appState.fileURL else { return }
        let before = coordinator.completedRenderCount
        coordinator.update(markdown: appState.markdownContent, fileURL: url, reloadToken: appState.reloadToken)
        _ = await pollMain { self.coordinator.completedRenderCount > before }
    }
    func pumpRunLoop(for seconds: TimeInterval) {
        RunLoop.main.run(mode: .default, before: Date().addingTimeInterval(seconds))
    }

    func eval(_ js: String) async throws -> Any? {
        try await webView.evaluateJavaScript(js)
    }

    func pollMain(
        timeout: Duration = .seconds(5),
        interval: Duration = .milliseconds(30),
        _ predicate: @escaping @MainActor () async -> Bool
    ) async -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while clock.now < deadline {
            pumpRunLoop(for: 0.02)
            if await predicate() {
                return true
            }
            try? await Task.sleep(for: interval)
        }
        pumpRunLoop(for: 0.02)
        return await predicate()
    }
}

private func makePNG(width: Int, height: Int, color: NSColor) throws -> Data {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: width,
        pixelsHigh: height,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else {
        throw NSError(domain: "MDViewTests", code: 1)
    }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    color.setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()
    NSGraphicsContext.restoreGraphicsState()
    guard let data = rep.representation(using: .png, properties: [:]) else {
        throw NSError(domain: "MDViewTests", code: 2)
    }
    return data
}

@Suite("WebView Regressions", .serialized)
@MainActor
struct WebViewRegressionTests {

    @Test func clickingInPageLocalAndExternalLinks() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-links-test-\(UUID().uuidString)")
        let subDir = dir.appendingPathComponent("sub dir")
        try FileManager.default.createDirectory(at: subDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let filler = String(repeating: "Line of text.\n\n", count: 40)
        let aURL = dir.appendingPathComponent("a.md")
        let bURL = subDir.appendingPathComponent("b.md")

        let aMarkdown = """
        # Top

        - [Go Same](#same-1)
        - [Go B](sub%20dir/b.md#target)
        - [Go Missing](missing.md)
        - [Go External](https://example.com/docs)
        - [Go Proto](//example.com/proto)
        - [Blocked](javascript:alert(1))

        \(filler)

        ## Content

        ## Same

        \(filler)

        ## Same

        Reached duplicate heading.
        """
        let bMarkdown = """
        # File B

        \(filler)

        ## Target

        Arrived at target.
        """
        try aMarkdown.write(to: aURL, atomically: true, encoding: .utf8)
        try bMarkdown.write(to: bURL, atomically: true, encoding: .utf8)

        let harness = try await WebViewHarness()
        harness.appState.directoryURL = dir
        harness.appState.loadFile(aURL, changeDirectory: false)
        await harness.syncFromAppState()

        let ids = try await harness.eval(
            "Array.from(document.querySelectorAll('#content h1, #content h2')).map(h => h.id)"
        ) as? [String]
        #expect(ids == ["top", "content-1", "same", "same-1"])

        let protoHref = try await harness.eval(
            "document.querySelector('a[href*=\"example.com/proto\"]')?.getAttribute('href')"
        ) as? String
        #expect(protoHref == "https://example.com/proto")

        let jsLinkCount = try await harness.eval(
            "document.querySelectorAll('a[href^=\"javascript:\"]').length"
        ) as? Int
        #expect(jsLinkCount == 0)

        _ = try await harness.eval("document.querySelector('a[href=\"#same-1\"]').click()")
        let scrolled = await harness.pollMain {
            let visible = try? await harness.eval("""
                (() => {
                    const r = document.getElementById('same-1')?.getBoundingClientRect();
                    return Boolean(r && window.scrollY > 100 && r.top >= -10 && r.top < window.innerHeight);
                })()
            """) as? Bool
            return visible == true
        }
        #expect(scrolled)
        #expect(harness.appState.fileURL?.standardizedFileURL.path == aURL.standardizedFileURL.path)

        // Scroll back to top so all links are in viewport before clicking
        _ = try await harness.eval("window.scrollTo(0, 0)")
        _ = try await harness.eval("document.querySelector('a[href*=\"missing.md\"]').click()")
        let beeped = await harness.pollMain { harness.missingTargetCount == 1 }
        #expect(beeped)
        #expect(harness.appState.fileURL?.standardizedFileURL.path == aURL.standardizedFileURL.path)

        _ = try await harness.eval("document.querySelector('a[href=\"https://example.com/docs\"]').click()")
        _ = try await harness.eval("document.querySelector('a[href=\"https://example.com/proto\"]').click()")
        let openedExternal = await harness.pollMain {
            harness.openedExternalURLs.contains { $0.absoluteString == "https://example.com/docs" } &&
            harness.openedExternalURLs.contains { $0.absoluteString == "https://example.com/proto" }
        }
        #expect(openedExternal)

        _ = try await harness.eval("document.querySelector('a[href*=\"b.md#target\"]').click()")
        let switchedToB = await harness.pollMain {
            harness.appState.fileURL?.standardizedFileURL.path == bURL.standardizedFileURL.path
        }
        #expect(switchedToB)
        #expect(harness.appState.directoryURL?.standardizedFileURL.path == dir.standardizedFileURL.path)

        await harness.syncFromAppState()
        let scrolledToTarget = await harness.pollMain {
            let visible = try? await harness.eval("""
                (() => {
                    const r = document.getElementById('target')?.getBoundingClientRect();
                    return Boolean(r && window.scrollY > 100 && r.top >= -10 && r.top < window.innerHeight);
                })()
            """) as? Bool
            return visible == true
        }
        #expect(scrolledToTarget)
        await harness.tearDown()
    }

    @Test func imageAutoReloadsWhenUpdatedOnDiskWithoutTouchingMarkdown() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-img-reload-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let imgURL = dir.appendingPathComponent("plot[1].png")
        let mdURL = dir.appendingPathComponent("doc.md")

        try makePNG(width: 16, height: 12, color: .red).write(to: imgURL)
        let dataURI = "data:image/png;base64," + (try makePNG(width: 4, height: 4, color: .green)).base64EncodedString()
        let markdown = """
        # Image Reload Test

        ![Plot](plot[1].png)

        <img id="data-srcset" srcset="\(dataURI) 1x, plot[1].png 2x" src="plot[1].png">
        """
        try markdown.write(to: mdURL, atomically: true, encoding: .utf8)

        let harness = try await WebViewHarness()
        await harness.render(markdown: markdown, fileURL: mdURL)

        let loadedInitial = await harness.pollMain {
            let w = try? await harness.eval("document.querySelector('#content img')?.naturalWidth") as? Int
            return w == 16
        }
        #expect(loadedInitial)

        let initialSrc = try await harness.eval("document.querySelector('#content img')?.getAttribute('src')") as? String
        #expect(initialSrc?.contains("_mdv=") == true)

        let srcsetPreserved = try await harness.eval("document.getElementById('data-srcset')?.getAttribute('srcset')?.startsWith('data:image/png;base64,')") as? Bool
        #expect(srcsetPreserved == true)

        try makePNG(width: 48, height: 24, color: .blue).write(to: imgURL, options: .atomic)

        let reloadedUpdated = await harness.pollMain(timeout: .seconds(4)) {
            let w = try? await harness.eval("document.querySelector('#content img')?.naturalWidth") as? Int
            return w == 48
        }
        #expect(reloadedUpdated)

        let updatedSrc = try await harness.eval("document.querySelector('#content img')?.getAttribute('src')") as? String
        #expect(updatedSrc != nil && updatedSrc != initialSrc)
        await harness.tearDown()
    }

    @Test func mermaidFailureDoesNotStickAroundAfterFix() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-mermaid-fix-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let mdURL = dir.appendingPathComponent("diagram.md")
        let brokenMarkdown = """
        # Diagram

        ```mermaid
        flowchart LR
            A -->
        ```
        """
        let fixedMarkdown = """
        # Diagram

        ```mermaid
        flowchart LR
            A[Start] --> B[End]
        ```
        """

        let harness = try await WebViewHarness()
        await harness.render(markdown: brokenMarkdown, fileURL: mdURL)

        let showedError = await harness.pollMain {
            let hasErr = try? await harness.eval("document.querySelector('#content pre.mermaid-error') !== null") as? Bool
            return hasErr == true
        }
        #expect(showedError)

        let orphansAfterFailure = try await harness.eval("""
            Array.from(document.body.children).filter(el =>
                el.id !== 'content' && el.id !== 'loading' && el.tagName !== 'SCRIPT'
            ).length
        """) as? Int
        #expect(orphansAfterFailure == 0)

        await harness.render(markdown: fixedMarkdown, fileURL: mdURL)

        let renderedFixed = await harness.pollMain {
            let hasSvg = try? await harness.eval("document.querySelector('#content .mermaid-container svg') !== null") as? Bool
            return hasSvg == true
        }
        #expect(renderedFixed)

        let remainingErrors = try await harness.eval("""
            document.querySelectorAll('.mermaid-error, .mermaid-error-message, [aria-roledescription="error"]').length
        """) as? Int
        #expect(remainingErrors == 0)

        let orphansAfterFix = try await harness.eval("""
            Array.from(document.body.children).filter(el =>
                el.id !== 'content' && el.id !== 'loading' && el.tagName !== 'SCRIPT'
            ).length
        """) as? Int
        #expect(orphansAfterFix == 0)
        await harness.tearDown()
    }

    @Test func largeMermaidDiagramFitsViewportAndSupportsZoomAndExpand() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-mermaid-large-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let mdURL = dir.appendingPathComponent("large.md")
        let largeMarkdown = """
        # Large Diagram

        ```mermaid
        flowchart LR
            A[Step One Very Long Node Label] --> B[Step Two Very Long Node Label]
            B --> C[Step Three Very Long Node Label]
            C --> D[Step Four Very Long Node Label]
            D --> E[Step Five Very Long Node Label]
            E --> F[Step Six Very Long Node Label]
            F --> G[Step Seven Very Long Node Label]
        ```
        """

        let harness = try await WebViewHarness()
        await harness.render(markdown: largeMarkdown, fileURL: mdURL)

        let rendered = await harness.pollMain {
            let ok = try? await harness.eval("document.querySelector('.mermaid-container[data-mermaid-diagram=\"rendered\"] svg') !== null") as? Bool
            return ok == true
        }
        #expect(rendered)

        let initialPct = try await harness.eval("parseInt(document.querySelector('.mermaid-zoom-label')?.textContent || '0', 10)") as? Int ?? 0
        #expect(initialPct > 0 && initialPct < 100)

        _ = try await harness.eval("document.querySelector('button[aria-label=\"Zoom in\"]').click()")
        let zoomedPct = try await harness.eval("parseInt(document.querySelector('.mermaid-zoom-label')?.textContent || '0', 10)") as? Int ?? 0
        #expect(zoomedPct > initialPct)

        _ = try await harness.eval("document.querySelector('button[aria-label=\"Fit diagram to view\"]').click()")
        let resetPct = try await harness.eval("parseInt(document.querySelector('.mermaid-zoom-label')?.textContent || '0', 10)") as? Int ?? 0
        #expect(resetPct == initialPct)

        _ = try await harness.eval("document.querySelector('button[aria-label=\"Expand diagram\"]').click()")
        let expanded = try await harness.eval("document.querySelector('.mermaid-container')?.classList.contains('mermaid-expanded')") as? Bool
        #expect(expanded == true)

        _ = try await harness.eval("window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))")
        let collapsed = try await harness.eval("document.querySelector('.mermaid-container')?.classList.contains('mermaid-expanded')") as? Bool
        #expect(collapsed == false)
        await harness.tearDown()
    }

    @Test func ganttChartRendersWithReadableLayoutAndContrast() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-mermaid-gantt-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let mdURL = dir.appendingPathComponent("milestones.md")
        let ganttMarkdown = """
        # Milestones / Release Plan

        ```mermaid
        gantt
            title Regional Services Edge Rollout
            dateFormat  YYYY-MM-DD
            axisFormat  %b %Y
            section Foundation (In Progress)
            PA Parity                 :active, parity, 2026-12-01, 21d
            Shadow                    :active, shadow, 2026-12-01, 35d
            section Traffic Cutover (Planned)
            RSv2 Cutover              :rsv2, after shadow, 30d
            RIB Cutover               :rib, after rsv2, 30d
            section Convergence
            Bastion GA sunset review  :milestone, after rib, 0d
        ```
        """

        let harness = try await WebViewHarness()
        await harness.render(markdown: ganttMarkdown, fileURL: mdURL)

        let rendered = await harness.pollMain {
            let ok = try? await harness.eval("document.querySelector('.mermaid-container[data-mermaid-diagram=\"rendered\"] svg .titleText') !== null") as? Bool
            return ok == true
        }
        #expect(rendered)

        // Verify Gantt SVG has generous width/height and high-contrast text fills
        let viewBoxWidth = try await harness.eval("document.querySelector('.mermaid-container svg')?.viewBox?.baseVal?.width || 0") as? Double ?? 0
        #expect(viewBoxWidth >= 800)

        let isDarkMode = try await harness.eval("window.matchMedia('(prefers-color-scheme: dark)').matches") as? Bool ?? false
        let activeTextFill = try await harness.eval("""
            (() => {
                const el = document.querySelector('.mermaid-container svg .activeText0');
                return el ? getComputedStyle(el).fill : '';
            })()
        """) as? String ?? ""
        let expectedFills: Set<String> = isDarkMode
            ? ["rgb(255, 255, 255)", "rgb(230, 237, 243)"]
            : ["rgb(255, 255, 255)", "rgb(36, 41, 47)"]
        #expect(expectedFills.contains(activeTextFill), "Unexpected Gantt text fill for dark=\(isDarkMode): \(activeTextFill)")
        await harness.tearDown()
    }
}
