import AppKit
import AVFoundation
import QuartzCore
import LofiCore
import IOKit
import OSLog

@MainActor
final class WallpaperEngine: NSObject, ObservableObject {
    @Published private(set) var status = "Wallpaper is off"
    private let store: LibraryStore
    private var window: NSWindow?
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var activeID: UUID?
    private var activeDisplay: CGDirectDisplayID?
    private var pausedSetting = false
    private var sleeping = false
    private var applying = false
    private var timer: Timer?
    private var service: io_service_t = 0
    private var port: IONotificationPortRef?
    private var notifier: io_object_t = 0
    private var lid = LidCycle(closed: false)
    private var failedID: UUID?
    private let logger = Logger(subsystem: "app.lofinight.desktop", category: "Playback")
    private var backupURL: URL { store.root.appendingPathComponent("previous-wallpapers.json") }
    private let lidChanged = Notification.Name("app.lofinight.desktop.lidChanged")
    struct PreviousWallpaper: Codable { var display: UInt32; var url: URL }

    init(store: LibraryStore) {
        self.store = store
        super.init()
        service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        lid = LidCycle(closed: readLid())
        let c = NSWorkspace.shared.notificationCenter
        c.addObserver(self, selector: #selector(activityChanged), name: NSWorkspace.didActivateApplicationNotification, object: nil)
        c.addObserver(self, selector: #selector(willSleep), name: NSWorkspace.willSleepNotification, object: nil)
        c.addObserver(self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
        c.addObserver(self, selector: #selector(screenSleep), name: NSWorkspace.screensDidSleepNotification, object: nil)
        c.addObserver(self, selector: #selector(screenWake), name: NSWorkspace.screensDidWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(displaysChanged), name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(activityChanged), name: NSWindow.didChangeOcclusionStateNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(activityChanged), name: .NSProcessInfoPowerStateDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(checkLid), name: lidChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(playbackFailed(_:)), name: .AVPlayerItemFailedToPlayToEndTime, object: nil)
        if service != 0, let port = IONotificationPortCreate(kIOMainPortDefault) {
            self.port = port
            if let source = IONotificationPortGetRunLoopSource(port)?.takeUnretainedValue() {
                CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
            }
            IOServiceAddInterestNotification(port, service, kIOGeneralInterest, { context, _, _, _ in
                // Callback posts a process-local notification; all state remains on the main actor.
                DispatchQueue.main.async { NotificationCenter.default.post(name: Notification.Name("app.lofinight.desktop.lidChanged"), object: nil) }
            }, nil, &notifier)
        }
        store.onChange = { [weak self] in self?.refresh() }
        timer = Timer.scheduledTimer(timeInterval: 2, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
        store.checkDay(); refresh()
    }
    private func readLid() -> Bool {
        guard service != 0, let value = IORegistryEntryCreateCFProperty(service,
            "AppleClamshellState" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? NSNumber else { return false }
        return value.boolValue
    }
    private func capturePreviousWallpapers() throws {
        // Record each display once for this activation, including newly attached displays.
        var entries = (try? JSONDecoder().decode([PreviousWallpaper].self, from: Data(contentsOf: backupURL))) ?? []
        for screen in NSScreen.screens {
            let id = displayID(screen)
            if !entries.contains(where: { $0.display == id }), let url = NSWorkspace.shared.desktopImageURL(for: screen) {
                entries.append(PreviousWallpaper(display: id, url: url))
            }
        }
        try JSONEncoder().encode(entries).write(to: backupURL, options: .atomic)
    }
    private func restoreWallpapers() {
        guard let bytes = try? Data(contentsOf: backupURL), let entries = try? JSONDecoder().decode([PreviousWallpaper].self, from: bytes) else { return }
        var failed = false
        for screen in NSScreen.screens {
            guard let entry = entries.first(where: { $0.display == displayID(screen) }) else { continue }
            do { try NSWorkspace.shared.setDesktopImageURL(entry.url, for: screen, options: [:]) }
            catch { failed = true; store.errorMessage = "Could not restore a previous wallpaper: \(error.localizedDescription)" }
        }
        if !failed { try? FileManager.default.removeItem(at: backupURL) }
    }
    func refresh(force: Bool = false) {
        guard !applying else { return }
        applying = true; defer { applying = false }
        guard store.document.wallpaperEnabled, let scene = store.selected else {
            closeMovie(); activeID = nil; restoreWallpapers(); status = "Wallpaper is off"; return
        }
        let screen = NSScreen.screens.first { CGDisplayIsBuiltin(displayID($0)) != 0 }
        let display = screen.map(displayID)
        let pauseChanged = pausedSetting != store.document.settings.animationsPaused
        if !force && activeID == scene.id && activeDisplay == display && !pauseChanged {
            updatePlayback(); return
        }
        if activeID != scene.id { failedID = nil }
        closeMovie(); activeID = scene.id; activeDisplay = display
        pausedSetting = store.document.settings.animationsPaused
        do {
            let movie = store.asset(scene.movie); let poster = store.asset(scene.poster)
            guard FileManager.default.fileExists(atPath: movie.path), FileManager.default.fileExists(atPath: poster.path) else {
                throw NSError(domain: "LoFiNight", code: 3, userInfo: [NSLocalizedDescriptionKey: "The selected video or poster is missing. Reimport the video or select another scene."])
            }
            try capturePreviousWallpapers()
            for displayScreen in NSScreen.screens {
                try NSWorkspace.shared.setDesktopImageURL(poster, for: displayScreen, options: [
                    .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue, .allowClipping: true
                ])
            }
            if let screen, !pausedSetting, failedID != scene.id { show(movie, on: screen) }
            updatePlayback()
        } catch {
            logger.error("Wallpaper failed: \(error.localizedDescription, privacy: .public)")
            activeID = nil
            store.errorMessage = error.localizedDescription; status = "Select another video"
        }
    }
    private func show(_ movie: URL, on screen: NSScreen) {
        let item = AVPlayerItem(url: movie); item.preferredForwardBufferDuration = 1
        let queue = AVQueuePlayer(); queue.isMuted = true; queue.preventsDisplaySleepDuringVideoPlayback = false
        queue.automaticallyWaitsToMinimizeStalling = false
        self.player = queue; looper = AVPlayerLooper(player: queue, templateItem: item)
        let w = NSWindow(contentRect: screen.frame, styleMask: .borderless, backing: .buffered, defer: false, screen: screen)
        w.setFrame(screen.frame, display: false)
        w.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        w.ignoresMouseEvents = true; w.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        w.isReleasedWhenClosed = false; w.backgroundColor = .black
        let view = NSView(frame: NSRect(origin: .zero, size: screen.frame.size)); view.wantsLayer = true
        let layer = AVPlayerLayer(player: queue); layer.videoGravity = .resizeAspectFill; layer.frame = view.bounds
        view.layer = layer; w.contentView = view; window = w; w.orderFrontRegardless()
    }
    private func updatePlayback() {
        let settings = store.document.settings
        let play = PlaybackPolicy.shouldPlay(enabled: store.document.wallpaperEnabled,
            paused: settings.animationsPaused, sleeping: sleeping, lidClosed: lid.closed,
            visible: window?.occlusionState.contains(.visible) == true,
            lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled, pauseInLowPower: settings.pauseInLowPower,
            activeApplicationID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            pauseApplicationIDs: settings.pauseApplicationIDs)
        if play { player?.play() } else { player?.pause() }
        if !store.document.wallpaperEnabled { status = "Wallpaper is off" }
        else if player == nil { status = settings.animationsPaused ? "Animations paused" : "Still wallpaper" }
        else { status = play ? "Playing on MacBook display" : "Playback paused to save energy" }
    }
    private func closeMovie() {
        player?.pause(); looper?.disableLooping(); player?.removeAllItems(); window?.close()
        window = nil; player = nil; looper = nil
    }
    @objc private func playbackFailed(_ n: Notification) {
        guard let item = n.object as? AVPlayerItem, player?.items().contains(item) == true else { return }
        failedID = activeID; closeMovie(); status = "Video unavailable · showing still"
        store.errorMessage = "Playback failed. The matching still is displayed; choose another video."
    }
    @objc private func activityChanged() { if !applying { updatePlayback() } }
    @objc private func tick() { checkLid(); store.checkDay(); updatePlayback() }
    @objc private func checkLid() {
        if lid.observe(readLid()), store.document.settings.rotateOnLidOpen, store.document.wallpaperEnabled {
            sleeping = false; store.next()
        }
        updatePlayback()
    }
    @objc private func willSleep() { lid.willSleep(); sleeping = true; updatePlayback() }
    @objc private func didWake() {
        sleeping = false
        let rotate = lid.didWake(closed: readLid())
        if rotate && store.document.settings.rotateOnLidOpen && store.document.wallpaperEnabled { store.next() }
        else { store.checkDay() }
        refresh(force: true)
    }
    @objc private func screenSleep() { sleeping = true; updatePlayback() }
    @objc private func screenWake() { sleeping = false; checkLid(); updatePlayback() }
    @objc private func displaysChanged() { refresh(force: true) }
    func shutdown() {
        timer?.invalidate(); closeMovie(); restoreWallpapers()
        NSWorkspace.shared.notificationCenter.removeObserver(self); NotificationCenter.default.removeObserver(self)
        if notifier != 0 { IOObjectRelease(notifier); notifier = 0 }
        if let port { IONotificationPortDestroy(port); self.port = nil }
        if service != 0 { IOObjectRelease(service); service = 0 }
    }
    private func displayID(_ screen: NSScreen) -> CGDirectDisplayID {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
