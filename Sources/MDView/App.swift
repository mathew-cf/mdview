import SwiftUI
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pendingOpenURL: URL?
    private var hasLaunched = false
    var openNewWindow: (() -> Void)?

    func applicationWillFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        hasLaunched = true
        NSApp.activate(ignoringOtherApps: true)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first else { return }
        handleOpenURL(url)
    }

    func application(_ application: NSApplication, openFile filename: String) -> Bool {
        handleOpenURL(URL(fileURLWithPath: filename))
        return true
    }

    func application(_ application: NSApplication, openFiles filenames: [String]) {
        guard let filename = filenames.first else { return }
        handleOpenURL(URL(fileURLWithPath: filename))
    }

    private func handleOpenURL(_ url: URL) {
        Log.debug("handleOpenURL: \(url.path) activeAppState=\(activeAppState() != nil) hasLaunched=\(hasLaunched)")
        if let appState = activeAppState() {
            _ = appState.openURL(url)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        pendingOpenURL = url
        if hasLaunched {
            openNewWindow?()
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    func consumePendingOpenURL(for appState: AppState) {
        guard let url = pendingOpenURL else { return }
        pendingOpenURL = nil
        Log.debug("consumePendingOpenURL: \(url.path)")
        _ = appState.openURL(url)
    }
}

@main
struct MDViewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup(id: "viewer") {
            AppWindowView(appDelegate: appDelegate)
        }
        .handlesExternalEvents(matching: [])
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Open…") {
                    Task { @MainActor in
                        activeAppState()?.openFileOrDirectory()
                    }
                }
                .keyboardShortcut("o")

                Button("Quick Open") {
                    Task { @MainActor in
                        activeAppState()?.showQuickOpen()
                    }
                }
                .keyboardShortcut("p")
            }
            CommandGroup(after: .textEditing) {
                Button("Find…") {
                    Task { @MainActor in
                        activeAppState()?.showFind()
                    }
                }
                .keyboardShortcut("f")
            }
            CommandGroup(after: .toolbar) {
                Button("Reload") {
                    Task { @MainActor in
                        activeAppState()?.reload()
                    }
                }
                .keyboardShortcut("r")

                Divider()

                Button("Zoom In") {
                    Task { @MainActor in
                        activeAppState()?.zoomIn()
                    }
                }
                .keyboardShortcut("+")

                Button("Zoom Out") {
                    Task { @MainActor in
                        activeAppState()?.zoomOut()
                    }
                }
                .keyboardShortcut("-")

                Button("Actual Size") {
                    Task { @MainActor in
                        activeAppState()?.resetZoom()
                    }
                }
                .keyboardShortcut("0")
            }
        }
        .defaultSize(width: 820, height: 700)
    }
}

private struct AppWindowView: View {
    let appDelegate: AppDelegate
    @StateObject private var appState = AppState()
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        ContentView()
            .environmentObject(appState)
            .frame(minWidth: 500, minHeight: 350)
            .background(
                WindowAccessor { window in
                    WindowRegistry.shared.register(window: window, state: appState)
                    appDelegate.openNewWindow = { openWindow(id: "viewer") }
                    appDelegate.consumePendingOpenURL(for: appState)
                }
            )
            .onAppear {
                appDelegate.openNewWindow = { openWindow(id: "viewer") }
                Task { @MainActor in
                    if !handleCommandLineArgs() {
                        appDelegate.consumePendingOpenURL(for: appState)
                    }
                }
            }
            .onOpenURL { url in
                Log.debug("onOpenURL: \(url.path)")
                _ = appState.openURL(url)
                NSApp.activate(ignoringOtherApps: true)
            }
    }

    @MainActor
    private func handleCommandLineArgs() -> Bool {
        let args = CommandLine.arguments
        guard args.count > 1 else { return false }
        guard !CommandLineState.didHandle else { return false }
        CommandLineState.didHandle = true

        let url = URL(fileURLWithPath: args[1])
        return appState.openURL(url)
    }
}

@MainActor
private enum CommandLineState {
    static var didHandle = false
}

private struct WindowAccessor: NSViewRepresentable {
    let onResolve: (NSWindow) -> Void

    func makeNSView(context: Context) -> NSView {
        let view = WindowAccessorView()
        view.onResolve = onResolve
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        if let view = nsView as? WindowAccessorView {
            view.onResolve = onResolve
            view.resolveIfPossible()
        }
    }
}

private final class WindowAccessorView: NSView {
    var onResolve: ((NSWindow) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        resolveIfPossible()
    }

    func resolveIfPossible() {
        if let window = window {
            onResolve?(window)
        }
    }
}

@MainActor
private func activeAppState() -> AppState? {
    if let keyWindow = NSApp.keyWindow,
       let appState = WindowRegistry.shared.appState(for: keyWindow) {
        return appState
    }

    return WindowRegistry.shared.anyAppState()
}

@MainActor
private final class WindowRegistry {
    static let shared = WindowRegistry()
    private struct Entry {
        let window: Weak<NSWindow>
        let state: Weak<AppState>
    }
    private var entries: [ObjectIdentifier: Entry] = [:]
    private var closeObservers: [ObjectIdentifier: NSObjectProtocol] = [:]

    func register(window: NSWindow, state: AppState) {
        let id = ObjectIdentifier(window)
        entries[id] = Entry(window: Weak(window), state: Weak(state))
        if closeObservers[id] == nil {
            closeObservers[id] = NotificationCenter.default.addObserver(
                forName: NSWindow.willCloseNotification,
                object: window,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.unregister(id: id)
                }
            }
        }
        cleanup()
    }

    func appState(for window: NSWindow) -> AppState? {
        cleanup()
        return entries[ObjectIdentifier(window)]?.state.value
    }

    func anyAppState() -> AppState? {
        cleanup()
        return entries.values.first { $0.window.value?.isVisible == true }?.state.value
            ?? entries.values.compactMap { $0.state.value }.first
    }

    private func unregister(id: ObjectIdentifier) {
        entries.removeValue(forKey: id)
        if let observer = closeObservers.removeValue(forKey: id) {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    private func cleanup() {
        let deadIDs = entries.compactMap { id, entry in
            (entry.window.value == nil || entry.state.value == nil) ? id : nil
        }
        for id in deadIDs {
            unregister(id: id)
        }
    }
}

private final class Weak<T: AnyObject> {
    weak var value: T?

    init(_ value: T) {
        self.value = value
    }
}
