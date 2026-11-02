import Foundation

public struct Attribution: Codable, Equatable, Sendable {
    public var author: String
    public var license: String
    public var sourceURL: URL?
    public init(author: String, license: String, sourceURL: URL? = nil) {
        self.author = author; self.license = license; self.sourceURL = sourceURL
    }
}

public struct Scene: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var title: String
    public var movie: String
    public var poster: String
    public var duration: Double
    public var attribution: Attribution?
    public init(id: UUID = UUID(), title: String, movie: String, poster: String,
                duration: Double, attribution: Attribution? = nil) {
        self.id = id; self.title = title; self.movie = movie; self.poster = poster
        self.duration = duration; self.attribution = attribution
    }
    public static func isSafeAssetPath(_ value: String) -> Bool {
        !value.isEmpty && !value.hasPrefix("/") && !value.contains("\\") &&
        value.split(separator: "/", omittingEmptySubsequences: false).allSatisfy {
            !$0.isEmpty && $0 != "." && $0 != ".."
        }
    }
}

public struct Settings: Codable, Equatable, Sendable {
    public var rotateDaily = true
    public var rotateOnLidOpen = true
    public var animationsPaused = false
    public var pauseInLowPower = true
    public var pauseApplicationIDs: [String] = []
    public init() {}
}

public struct LibraryDocument: Codable, Equatable, Sendable {
    public var schemaVersion = 1
    public var scenes: [Scene] = []
    public var selectedID: UUID?
    public var settings = Settings()
    public var lastRotationDay = ""
    public var wallpaperEnabled = false
    public var onboardingCompleted = false
    public init() {}
    public func validated() throws -> LibraryDocument {
        guard schemaVersion == 1 else { throw LibraryError.unsupportedVersion(schemaVersion) }
        guard Set(scenes.map(\.id)).count == scenes.count,
              scenes.allSatisfy({ Scene.isSafeAssetPath($0.movie) && Scene.isSafeAssetPath($0.poster) &&
                  $0.duration.isFinite && $0.duration > 0 && !$0.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty })
        else { throw LibraryError.invalidLibrary }
        return self
    }
    public mutating func advance(by offset: Int = 1) {
        guard !scenes.isEmpty else { selectedID = nil; return }
        let index = scenes.firstIndex(where: { $0.id == selectedID }) ?? 0
        selectedID = scenes[(index + max(0, offset) % scenes.count) % scenes.count].id
    }
}

public enum LibraryError: LocalizedError {
    case unsupportedVersion(Int), invalidLibrary
    public var errorDescription: String? {
        switch self {
        case .unsupportedVersion(let version): return "This library uses version \(version). Install a newer Lo-fi Night to open it."
        case .invalidLibrary: return "The library contains invalid entries. Your saved files have not been changed."
        }
    }
}

public enum DailyRotation {
    public static func dayString(_ date: Date, calendar: Calendar = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar; formatter.timeZone = calendar.timeZone; formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
    public static func elapsedDays(since previous: String, now: Date, calendar: Calendar = .autoupdatingCurrent) -> Int {
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = calendar; formatter.timeZone = calendar.timeZone; formatter.dateFormat = "yyyy-MM-dd"
        guard let before = formatter.date(from: previous) else { return 0 }
        return max(0, calendar.dateComponents([.day], from: calendar.startOfDay(for: before),
            to: calendar.startOfDay(for: now)).day ?? 0)
    }
}

public struct LidCycle: Sendable {
    public private(set) var closed: Bool
    private var pending: Bool
    public init(closed: Bool) { self.closed = closed; self.pending = closed }
    public mutating func observe(_ value: Bool) -> Bool {
        guard value != closed else { return false }
        closed = value
        if value { pending = true; return false }
        guard pending else { return false }
        pending = false; return true
    }
    public mutating func willSleep() { pending = true }
    public mutating func didWake(closed value: Bool) -> Bool {
        closed = value
        guard !value && pending else { return false }
        pending = false; return true
    }
}

public enum PlaybackPolicy {
    public static func shouldPlay(enabled: Bool, paused: Bool, sleeping: Bool, lidClosed: Bool,
        visible: Bool, lowPower: Bool, pauseInLowPower: Bool, activeApplicationID: String?,
        pauseApplicationIDs: [String]) -> Bool {
        enabled && !paused && !sleeping && !lidClosed && visible &&
        !(lowPower && pauseInLowPower) &&
        !pauseApplicationIDs.contains(where: { $0 == activeApplicationID })
    }
}
