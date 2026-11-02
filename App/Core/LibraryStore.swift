import AppKit
import AVFoundation
import Combine
import LofiCore

@MainActor
final class LibraryStore: ObservableObject {
    @Published private(set) var document = LibraryDocument()
    @Published var errorMessage: String?
    @Published private(set) var importing = false
    @Published private(set) var canWrite = true
    let root: URL
    var onChange: (() -> Void)?
    var selected: Scene? { document.scenes.first { $0.id == document.selectedID } ?? document.scenes.first }
    var manifest: URL { root.appendingPathComponent("library.json") }

    init(root: URL? = nil) {
        self.root = root ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Lo-fi Night", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: self.root, withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: manifest.path) {
                document = try JSONDecoder().decode(LibraryDocument.self, from: Data(contentsOf: manifest)).validated()
                if !document.scenes.contains(where: { $0.id == document.selectedID }) { document.selectedID = document.scenes.first?.id }
            } else { try installStarterPack(); try persist() }
        } catch { canWrite = false; errorMessage = error.localizedDescription }
    }

    func asset(_ path: String) -> URL { root.appendingPathComponent(path) }
    func persist() throws {
        guard canWrite else { return }
        _ = try document.validated()
        let encoder = JSONEncoder(); encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(document).write(to: manifest, options: .atomic)
    }
    private func changed() {
        do { try persist(); onChange?() } catch { errorMessage = error.localizedDescription }
    }
    func select(_ scene: Scene, apply: Bool = true) {
        guard canWrite else { return }
        document.selectedID = scene.id
        if apply { document.wallpaperEnabled = true; document.lastRotationDay = DailyRotation.dayString(Date()) }
        changed()
    }
    func next() {
        guard canWrite, !document.scenes.isEmpty else { return }
        document.advance(); document.lastRotationDay = DailyRotation.dayString(Date()); changed()
    }
    func checkDay() {
        guard canWrite else { return }
        let now = Date(); let today = DailyRotation.dayString(now)
        guard document.lastRotationDay != today else { return }
        if document.settings.rotateDaily {
            document.advance(by: DailyRotation.elapsedDays(since: document.lastRotationDay, now: now))
        }
        document.lastRotationDay = today; changed()
    }
    func updateSettings(_ edit: (inout Settings) -> Void) {
        guard canWrite else { return }; edit(&document.settings); changed()
    }
    func setEnabled(_ enabled: Bool) {
        guard canWrite else { return }; document.wallpaperEnabled = enabled; changed()
    }
    func completeOnboarding() { guard canWrite else { return }; document.onboardingCompleted = true; changed() }
    func rename(_ scene: Scene, title: String) {
        guard canWrite, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let i = document.scenes.firstIndex(where: { $0.id == scene.id }) else { return }
        document.scenes[i].title = title; changed()
    }
    func move(_ scene: Scene, offset: Int) {
        guard canWrite, let index = document.scenes.firstIndex(where: { $0.id == scene.id }),
            document.scenes.indices.contains(index + offset) else { return }
        document.scenes.swapAt(index, index + offset); changed()
    }
    func remove(_ scene: Scene) {
        guard canWrite else { return }
        document.scenes.removeAll { $0.id == scene.id }
        if document.selectedID == scene.id { document.selectedID = document.scenes.first?.id }
        if document.scenes.isEmpty { document.wallpaperEnabled = false }
        changed()
        // Only remove this app's managed files, after successfully saving the new manifest.
        guard let saved = try? JSONDecoder().decode(LibraryDocument.self, from: Data(contentsOf: manifest)),
              !saved.scenes.contains(where: { $0.id == scene.id }) else { return }
        for path in [scene.movie, scene.poster] where !document.scenes.contains(where: { $0.movie == path || $0.poster == path }) {
            try? FileManager.default.removeItem(at: asset(path))
        }
    }
    func installStarterPack() throws {
        guard let bundled = Bundle.main.resourceURL?.appendingPathComponent("StarterPack"),
              let bytes = try? Data(contentsOf: bundled.appendingPathComponent("manifest.json")) else {
            throw NSError(domain: "LoFiNight", code: 1, userInfo: [NSLocalizedDescriptionKey: "The starter pack is missing. Reinstall Lo-fi Night."])
        }
        let scenes = try JSONDecoder().decode([Scene].self, from: bytes)
        var check = LibraryDocument(); check.scenes = scenes; _ = try check.validated()
        for scene in scenes {
            for path in [scene.movie, scene.poster] {
                let dest = asset(path)
                try FileManager.default.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
                if !FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.copyItem(at: bundled.appendingPathComponent(path), to: dest)
                }
            }
        }
        document.scenes = scenes; document.selectedID = scenes.first?.id
    }
    func importFiles(_ urls: [URL]) async {
        guard canWrite, !importing else { return }
        importing = true; defer { importing = false }
        var failures: [String] = []
        for url in urls {
            let scope = url.startAccessingSecurityScopedResource()
            defer { if scope { url.stopAccessingSecurityScopedResource() } }
            let id = UUID(); let folder = root.appendingPathComponent(id.uuidString, isDirectory: true)
            do {
                guard ["mp4", "mov"].contains(url.pathExtension.lowercased()) else { throw ImportError.unsupported }
                let source = AVURLAsset(url: url)
                let playable = try await source.load(.isPlayable)
                let tracks = try await source.loadTracks(withMediaType: .video)
                let duration = try await source.load(.duration).seconds
                guard playable, !tracks.isEmpty, duration.isFinite, duration > 0 else { throw ImportError.unplayable }
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                let movie = folder.appendingPathComponent("video." + url.pathExtension.lowercased())
                try await Task.detached(priority: .userInitiated) {
                    try FileManager.default.copyItem(at: url, to: movie)
                }.value
                let generator = AVAssetImageGenerator(asset: AVURLAsset(url: movie))
                generator.appliesPreferredTrackTransform = true
                generator.maximumSize = CGSize(width: 1920, height: 1080)
                let image = try await generator.image(at: .zero).image
                let rep = NSBitmapImageRep(cgImage: image)
                guard let png = rep.representation(using: .png, properties: [:]) else { throw ImportError.unplayable }
                let poster = folder.appendingPathComponent("poster.png"); try png.write(to: poster, options: .atomic)
                let scene = Scene(id: id, title: url.deletingPathExtension().lastPathComponent,
                    movie: id.uuidString + "/" + movie.lastPathComponent, poster: id.uuidString + "/poster.png", duration: duration)
                document.scenes.append(scene)
                if document.selectedID == nil { document.selectedID = scene.id }
                try persist()
            } catch {
                document.scenes.removeAll { $0.id == id }
                try? FileManager.default.removeItem(at: folder)
                failures.append("\(url.lastPathComponent): \(error.localizedDescription)")
            }
        }
        changed()
        if !failures.isEmpty { errorMessage = failures.joined(separator: "\n") }
    }
    enum ImportError: LocalizedError {
        case unsupported, unplayable
        var errorDescription: String? {
            switch self {
            case .unsupported: return "Choose an MP4 or MOV video."
            case .unplayable: return "This file does not contain a playable video track."
            }
        }
    }
}
