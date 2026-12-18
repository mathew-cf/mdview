import Foundation

actor FileWatcher {
    private let url: URL
    private let callback: @Sendable () -> Void
    private let onDetach: (@Sendable () -> Void)?
    private var source: DispatchSourceFileSystemObject?
    private var fileDescriptor: Int32 = -1
    private var isStopped = false
    private var generation: UInt64 = 0
    private var reattachTask: Task<Void, Never>?

    var isAttached: Bool {
        source != nil && !isStopped
    }

    init(
        url: URL,
        onDetach: (@Sendable () -> Void)? = nil,
        callback: @escaping @Sendable () -> Void
    ) {
        self.url = url
        self.onDetach = onDetach
        self.callback = callback
    }
    func start() {
        isStopped = false
        reattachTask?.cancel()
        reattachTask = nil
        cancelSource()
        _ = attach()
    }

    @discardableResult
    private func attach() -> Bool {
        cancelSource()
        let fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else { return false }
        fileDescriptor = fd
        generation &+= 1
        let gen = generation

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .delete, .rename, .revoke],
            queue: .global(qos: .utility)
        )

        source.setEventHandler { [weak self] in
            let rawFlags = source.data.rawValue
            Task { [weak self] in
                await self?.handleEvent(rawFlags: rawFlags, generation: gen)
            }
        }

        source.setCancelHandler {
            close(fd)
        }

        self.source = source
        source.resume()
        return true
    }

    private func cancelSource() {
        generation &+= 1
        source?.cancel()
        source = nil
        fileDescriptor = -1
    }

    func stop() {
        isStopped = true
        reattachTask?.cancel()
        reattachTask = nil
        cancelSource()
    }

    deinit {
        reattachTask?.cancel()
        source?.cancel()
    }

    private func handleEvent(rawFlags: UInt, generation: UInt64) {
        guard !isStopped, generation == self.generation else { return }

        let flags = DispatchSource.FileSystemEvent(rawValue: rawFlags)
        if flags.contains(.delete) || flags.contains(.rename) || flags.contains(.revoke) {
            reattachTask?.cancel()
            reattachTask = nil
            if attach() {
                callback()
            } else {
                reattachTask = Task { [weak self] in
                    await self?.reattachAfterReplacement()
                }
            }
            return
        }

        callback()
    }

    private func reattachAfterReplacement() async {
        for _ in 0..<12 {
            try? await Task.sleep(for: .milliseconds(125))
            guard !isStopped, !Task.isCancelled else { return }
            if attach() {
                callback()
                return
            }
        }
        guard !isStopped, !Task.isCancelled else { return }
        onDetach?()
    }
}

actor AssetWatcher {
    private let debounceDuration: Duration
    private let onChange: @Sendable ([URL]) -> Void
    private var fileWatchers: [String: (url: URL, watcher: FileWatcher)] = [:]
    private var missingByDir: [String: [String: URL]] = [:]
    private var dirWatchers: [String: FileWatcher] = [:]
    private var pendingURLs: [String: URL] = [:]
    private var debounceTask: Task<Void, Never>?
    private var generation: UInt64 = 0
    private var isStopped = false
    init(
        debounceDuration: Duration = .milliseconds(50),
        onChange: @escaping @Sendable ([URL]) -> Void
    ) {
        self.debounceDuration = debounceDuration
        self.onChange = onChange
    }

    func update(urls: [URL]) async {
        isStopped = false
        generation &+= 1
        let gen = generation

        var desired: [String: URL] = [:]
        for url in urls where url.isFileURL {
            let standardized = url.standardizedFileURL
            desired[standardized.path] = standardized
        }

        var removedWatchers: [FileWatcher] = []
        for path in Array(fileWatchers.keys) where desired[path] == nil {
            if let entry = fileWatchers.removeValue(forKey: path) {
                removedWatchers.append(entry.watcher)
            }
        }
        for watcher in removedWatchers {
            await watcher.stop()
        }
        guard !isStopped, gen == generation else { return }

        var newMissingByDir: [String: [String: URL]] = [:]
        for (path, url) in desired {
            guard !isStopped, gen == generation else { return }
            if let existing = fileWatchers[path], await existing.watcher.isAttached {
                continue
            }
            if let stale = fileWatchers.removeValue(forKey: path) {
                await stale.watcher.stop()
                guard !isStopped, gen == generation else { return }
            }
            if FileManager.default.fileExists(atPath: path) {
                await startFileWatcher(path: path, url: url, generation: gen)
            } else {
                let dirPath = url.deletingLastPathComponent().standardizedFileURL.path
                newMissingByDir[dirPath, default: [:]][path] = url
            }
        }
        guard !isStopped, gen == generation else { return }

        missingByDir = newMissingByDir
        await syncDirectoryWatchers(generation: gen)
    }

    func stop() async {
        isStopped = true
        generation &+= 1
        debounceTask?.cancel()
        debounceTask = nil
        pendingURLs.removeAll()
        missingByDir.removeAll()

        let files = Array(fileWatchers.values)
        fileWatchers.removeAll()
        for entry in files {
            await entry.watcher.stop()
        }

        let dirs = Array(dirWatchers.values)
        dirWatchers.removeAll()
        for watcher in dirs {
            await watcher.stop()
        }
    }

    private func startFileWatcher(path: String, url: URL, generation gen: UInt64) async {
        let watcher = FileWatcher(
            url: url,
            onDetach: { [weak self] in
                Task { [weak self] in
                    await self?.handleFileDetached(path: path, url: url, generation: gen)
                }
            },
            callback: { [weak self] in
                Task { [weak self] in
                    await self?.recordChange(url)
                }
            }
        )
        fileWatchers[path] = (url: url, watcher: watcher)
        await watcher.start()
        if isStopped || gen != generation {
            if fileWatchers[path]?.watcher === watcher {
                fileWatchers.removeValue(forKey: path)
            }
            await watcher.stop()
        }
    }

    private func handleFileDetached(path: String, url: URL, generation gen: UInt64) async {
        guard !isStopped, gen == generation else { return }
        if let entry = fileWatchers.removeValue(forKey: path) {
            await entry.watcher.stop()
        }
        guard !isStopped, gen == generation else { return }
        if FileManager.default.fileExists(atPath: path) {
            await startFileWatcher(path: path, url: url, generation: gen)
            recordChange(url)
            return
        }
        let dirPath = url.deletingLastPathComponent().standardizedFileURL.path
        missingByDir[dirPath, default: [:]][path] = url
        await syncDirectoryWatchers(generation: gen)
    }

    private func syncDirectoryWatchers(generation gen: UInt64) async {
        var removed: [FileWatcher] = []
        for dirPath in Array(dirWatchers.keys) where missingByDir[dirPath] == nil {
            if let watcher = dirWatchers.removeValue(forKey: dirPath) {
                removed.append(watcher)
            }
        }
        for watcher in removed {
            await watcher.stop()
        }
        guard !isStopped, gen == generation else { return }

        for dirPath in Array(missingByDir.keys) where dirWatchers[dirPath] == nil {
            guard !isStopped, gen == generation else { return }
            guard FileManager.default.fileExists(atPath: dirPath) else { continue }
            let dirURL = URL(fileURLWithPath: dirPath)
            let watcher = FileWatcher(url: dirURL) { [weak self] in
                Task { [weak self] in
                    await self?.checkMissingAssets(in: dirPath, generation: gen)
                }
            }
            dirWatchers[dirPath] = watcher
            await watcher.start()
            if isStopped || gen != generation {
                if dirWatchers[dirPath] === watcher {
                    dirWatchers.removeValue(forKey: dirPath)
                }
                await watcher.stop()
                return
            }
        }
    }

    private func checkMissingAssets(in dirPath: String, generation gen: UInt64) async {
        guard !isStopped, gen == generation else { return }
        guard var missing = missingByDir[dirPath] else { return }
        var appeared: [(String, URL)] = []
        for (path, url) in missing where FileManager.default.fileExists(atPath: path) {
            appeared.append((path, url))
        }
        guard !appeared.isEmpty else { return }

        for (path, _) in appeared {
            missing.removeValue(forKey: path)
        }
        if missing.isEmpty {
            missingByDir.removeValue(forKey: dirPath)
        } else {
            missingByDir[dirPath] = missing
        }

        for (path, url) in appeared {
            guard !isStopped, gen == generation else { return }
            await startFileWatcher(path: path, url: url, generation: gen)
            recordChange(url)
        }

        guard !isStopped, gen == generation else { return }
        if missingByDir[dirPath] == nil {
            await syncDirectoryWatchers(generation: gen)
        }
    }

    private func recordChange(_ url: URL) {
        pendingURLs[url.path] = url
        debounceTask?.cancel()
        let delay = debounceDuration
        debounceTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            await self?.flushPending()
        }
    }

    private func flushPending() {
        guard !pendingURLs.isEmpty else { return }
        let urls = Array(pendingURLs.values)
        pendingURLs.removeAll()
        debounceTask = nil
        onChange(urls)
    }
}
