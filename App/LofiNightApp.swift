import AppKit
import SwiftUI
import ServiceManagement
import UniformTypeIdentifiers
import LofiCore

@MainActor
final class AppController: NSObject, NSApplicationDelegate, ObservableObject {
    let store: LibraryStore
    @Published var engine: WallpaperEngine?
    @Published var loginEnabled = false
    @Published var previewScene: LofiCore.Scene?
    private var libraryWindow: NSWindow?
    private let uiTest: Bool
    override init() {
        uiTest = CommandLine.arguments.contains("--ui-test") || CommandLine.arguments.contains("--render-preview") || CommandLine.arguments.contains("--integration-test")
        let testRoot = uiTest ? FileManager.default.temporaryDirectory.appendingPathComponent("LoFiNight-UI-\(ProcessInfo.processInfo.processIdentifier)") : nil
        store = LibraryStore(root: testRoot)
        super.init()
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        if !uiTest && store.canWrite { engine = WallpaperEngine(store: store) }
        loginEnabled = SMAppService.mainApp.status == .enabled
        if !store.document.onboardingCompleted || CommandLine.arguments.contains("--show-library") || uiTest { openLibrary() }
        if CommandLine.arguments.contains("--render-preview") { renderPreview() }
        if CommandLine.arguments.contains("--integration-test") { Task { await runIntegrationTests() } }
    }
    private func renderPreview() {
        guard let position = CommandLine.arguments.firstIndex(of: "--render-preview"),
              CommandLine.arguments.count > position + 1 else { NSApp.terminate(nil); return }
        let path = CommandLine.arguments[position + 1]
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
            guard let self else { exit(1) }
            let renderer = ImageRenderer(content: LibraryView(controller: self, store: self.store)
                .frame(width: 1120, height: 1240).preferredColorScheme(.dark))
            renderer.scale = 1
            guard let image = renderer.cgImage else { exit(1) }
            let rep = NSBitmapImageRep(cgImage: image)
            do { try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path)); print("Rendered SwiftUI preview: \(path)") }
            catch { print(error); exit(1) }
            NSApp.terminate(nil)
        }
    }
    private func runIntegrationTests() async {
        do {
            let starterCount = store.document.scenes.count
            guard store.canWrite, starterCount >= 1 else { throw TestFailure.failed("Starter installation") }
            let originalIDs = store.document.scenes.map(\.id)
            let original = store.asset(store.document.scenes[0].movie)
            await store.importFiles([original])
            guard store.document.scenes.count == starterCount + 1 else { throw TestFailure.failed("Video import") }
            let imported = store.document.scenes.last!
            guard FileManager.default.fileExists(atPath: store.asset(imported.poster).path) else { throw TestFailure.failed("Poster generation") }
            store.rename(imported, title: "Integration test import")
            store.move(imported, offset: -1)
            store.select(imported, apply: false)
            let reopened = LibraryStore(root: store.root)
            guard reopened.document.selectedID == imported.id, reopened.selected?.title == "Integration test import" else { throw TestFailure.failed("Stable persistence") }
            store.remove(imported)
            guard store.document.scenes.count == starterCount, FileManager.default.fileExists(atPath: original.path) else { throw TestFailure.failed("Remove preserves original") }
            let invalid = store.root.appendingPathComponent("invalid.mp4")
            try Data("not a video".utf8).write(to: invalid)
            await store.importFiles([invalid])
            guard store.document.scenes.count == starterCount, store.errorMessage != nil else { throw TestFailure.failed("Invalid media rejection") }
            store.errorMessage = nil
            guard Set(store.document.scenes.map(\.id)) == Set(originalIDs) else { throw TestFailure.failed("Starter IDs preserved") }
            let futureRoot = store.root.appendingPathComponent("future", isDirectory: true)
            try FileManager.default.createDirectory(at: futureRoot, withIntermediateDirectories: true)
            var future = LibraryDocument(); future.schemaVersion = 99
            let futureBytes = try JSONEncoder().encode(future)
            try futureBytes.write(to: futureRoot.appendingPathComponent("library.json"))
            let incompatible = LibraryStore(root: futureRoot)
            incompatible.next()
            guard !incompatible.canWrite, try Data(contentsOf: incompatible.manifest) == futureBytes else { throw TestFailure.failed("Future library is preserved") }
            print("PASS: starter installation, real video import, poster generation, rename/reorder, stable persistence, removal, corrupt-media rejection and future-version preservation.")
            NSApp.terminate(nil)
        } catch { fputs("Integration failure: \(error)\n", stderr); exit(1) }
    }
    private enum TestFailure: Error { case failed(String) }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool { openLibrary(); return true }
    func applicationWillTerminate(_ notification: Notification) { engine?.shutdown() }
    func applicationDidBecomeActive(_ notification: Notification) { loginEnabled = SMAppService.mainApp.status == .enabled }
    func openLibrary() {
        if libraryWindow == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1120, height: 780),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            window.title = "Lo-fi Night"; window.titlebarAppearsTransparent = true
            window.backgroundColor = NSColor(red: 0.035, green: 0.045, blue: 0.085, alpha: 1)
            window.minSize = NSSize(width: 960, height: 680); window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: LibraryView(controller: self, store: store).preferredColorScheme(.dark))
            window.center(); libraryWindow = window
        }
        libraryWindow?.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true)
    }
    func importVideos() {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie]
        panel.allowsMultipleSelection = true; panel.canChooseDirectories = false
        panel.message = "Add MP4 or MOV videos to your private, offline library. Originals stay where they are."
        if panel.runModal() == .OK { Task { await store.importFiles(panel.urls) } }
    }
    func addPauseApplication() {
        let panel = NSOpenPanel(); panel.allowedContentTypes = [.applicationBundle]; panel.allowsMultipleSelection = true
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        if panel.runModal() == .OK {
            let ids = panel.urls.compactMap { Bundle(url: $0)?.bundleIdentifier }
            store.updateSettings { $0.pauseApplicationIDs = Array(Set($0.pauseApplicationIDs + ids)).sorted() }
        }
    }
    func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginEnabled = SMAppService.mainApp.status == .enabled
            if SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        } catch { store.errorMessage = error.localizedDescription; loginEnabled = SMAppService.mainApp.status == .enabled }
    }
    func preview(_ scene: LofiCore.Scene) { previewScene = scene; openLibrary() }
    var playbackStatus: String { engine?.status ?? "Preview mode · desktop unchanged" }
}

@main
struct LofiNightApp: App {
    @NSApplicationDelegateAdaptor(AppController.self) private var controller
    var body: some SwiftUI.Scene {
        MenuBarExtra("Lo-fi Night", systemImage: "moon.stars") {
            MenuContent(controller: controller, store: controller.store)
        }
    }
}

struct MenuContent: View {
    @ObservedObject var controller: AppController
    @ObservedObject var store: LibraryStore
    var body: some View {
        Text(store.selected?.title ?? "Lo-fi Night")
        Button("Open library…") { controller.openLibrary() }.keyboardShortcut("o")
        Divider()
        Button("Next wallpaper") { store.next() }.disabled(store.document.scenes.isEmpty)
        Toggle("Pause animations", isOn: Binding(get: { store.document.settings.animationsPaused }, set: { value in store.updateSettings { $0.animationsPaused = value } }))
        Button("Restore previous wallpaper") { store.setEnabled(false) }
        Divider()
        Button("Quit Lo-fi Night") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
