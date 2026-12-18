import Foundation
import Testing
@testable import MDView

private actor ChangeCollector {
    private var batches: [[URL]] = []

    func record(_ urls: [URL]) {
        batches.append(urls)
    }

    func contains(path: String) -> Bool {
        batches.contains { batch in
            batch.contains { $0.standardizedFileURL.path == path }
        }
    }

    func count() -> Int {
        batches.count
    }
}

private func waitUntil(
    timeout: Duration = .seconds(3),
    pollInterval: Duration = .milliseconds(25),
    _ predicate: @escaping @Sendable () async -> Bool
) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now + timeout
    while clock.now < deadline {
        if await predicate() {
            return true
        }
        try? await Task.sleep(for: pollInterval)
    }
    return await predicate()
}

@Suite("AssetWatcher & FileWatcher")
struct AssetWatcherTests {

    @Test func detectsInPlaceImageOverwrite() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-asset-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let imageURL = dir.appendingPathComponent("diagram.png").standardizedFileURL
        try Data([0x89, 0x50, 0x4E, 0x47]).write(to: imageURL)

        let collector = ChangeCollector()
        let watcher = AssetWatcher(debounceDuration: .milliseconds(25)) { urls in
            Task { await collector.record(urls) }
        }
        await watcher.update(urls: [imageURL])

        try? await Task.sleep(for: .milliseconds(50))
        try Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A]).write(to: imageURL)

        let detected = await waitUntil { await collector.contains(path: imageURL.path) }
        await watcher.stop()
        #expect(detected)
    }

    @Test func detectsAtomicReplaceViaRename() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-atomic-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let imageURL = dir.appendingPathComponent("chart.svg").standardizedFileURL
        try "<svg width='10' height='10'/>".write(to: imageURL, atomically: true, encoding: .utf8)

        let collector = ChangeCollector()
        let watcher = AssetWatcher(debounceDuration: .milliseconds(25)) { urls in
            Task { await collector.record(urls) }
        }
        await watcher.update(urls: [imageURL])

        try? await Task.sleep(for: .milliseconds(50))

        try "<svg width='20' height='20'/>".write(to: imageURL, atomically: true, encoding: .utf8)
        let firstDetected = await waitUntil { await collector.count() >= 1 }
        #expect(firstDetected)

        let countBeforeSecond = await collector.count()
        try "<svg width='30' height='30'/>".write(to: imageURL, atomically: true, encoding: .utf8)
        let secondDetected = await waitUntil { await collector.count() > countBeforeSecond }
        await watcher.stop()
        #expect(secondDetected)
    }

    @Test func detectsMissingAssetCreatedLater() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-missing-asset-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let imageURL = dir.appendingPathComponent("late.png").standardizedFileURL

        let collector = ChangeCollector()
        let watcher = AssetWatcher(debounceDuration: .milliseconds(25)) { urls in
            Task { await collector.record(urls) }
        }
        await watcher.update(urls: [imageURL])

        try? await Task.sleep(for: .milliseconds(50))
        try Data([1, 2, 3, 4]).write(to: imageURL)

        let detected = await waitUntil { await collector.contains(path: imageURL.path) }
        await watcher.stop()
        #expect(detected)
    }

    @Test @MainActor func appStateKeepsWatchingNewFileAfterSwitching() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("mdview-appstate-watch-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }

        let aURL = dir.appendingPathComponent("a.md")
        let bURL = dir.appendingPathComponent("b.md")
        try "# File A".write(to: aURL, atomically: true, encoding: .utf8)
        try "# File B v1".write(to: bURL, atomically: true, encoding: .utf8)

        let appState = AppState()
        appState.loadFile(aURL)
        appState.loadFile(bURL)
        try? await Task.sleep(for: .milliseconds(100))

        try "# File B v2".write(to: bURL, atomically: true, encoding: .utf8)
        let updated = await waitUntil {
            await MainActor.run { appState.markdownContent == "# File B v2" }
        }
        appState.loadDirectory(dir)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(updated)
    }
}
