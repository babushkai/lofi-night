import XCTest
@testable import LofiCore
final class LofiCoreTests: XCTestCase {
    func testDuplicateWakeAndDockedLidCycles() {
        var lid = LidCycle(closed: false)
        XCTAssertFalse(lid.observe(false)); XCTAssertFalse(lid.observe(true)); XCTAssertTrue(lid.observe(false))
        XCTAssertFalse(lid.didWake(closed: false)); XCTAssertFalse(lid.observe(false))
        lid.willSleep(); XCTAssertFalse(lid.didWake(closed: true)); XCTAssertTrue(lid.observe(false))
        XCTAssertFalse(lid.didWake(closed: false))
        lid.willSleep(); XCTAssertTrue(lid.didWake(closed: false)); XCTAssertFalse(lid.didWake(closed: false))
        XCTAssertFalse(lid.observe(true)); XCTAssertTrue(lid.observe(false))
    }
    func testCalendarDaysAcrossDSTAndMissedDays() {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Amsterdam")!
        let date = c.date(from: DateComponents(year: 2026, month: 10, day: 26))!
        XCTAssertEqual(DailyRotation.elapsedDays(since: "2026-10-24", now: date, calendar: c), 2)
        XCTAssertEqual(DailyRotation.elapsedDays(since: "2026-10-26", now: date, calendar: c), 0)
        XCTAssertEqual(DailyRotation.elapsedDays(since: "2026-10-27", now: date, calendar: c), 0)
        XCTAssertEqual(DailyRotation.elapsedDays(since: "", now: date, calendar: c), 0)
    }
    func testStableSelectionAndWrap() throws {
        var library = LibraryDocument()
        library.advance(); XCTAssertNil(library.selectedID)
        let first = Scene(title: "A", movie: "a/video.mp4", poster: "a/poster.png", duration: 10)
        library.scenes = [first]; library.selectedID = first.id; library.advance(by: 4)
        XCTAssertEqual(library.selectedID, first.id)
        let second = Scene(title: "B", movie: "b/video.mp4", poster: "b/poster.png", duration: 10)
        library.scenes.append(second); library.advance(); XCTAssertEqual(library.selectedID, second.id)
        library.scenes.reverse(); XCTAssertEqual(library.selectedID, second.id)
        library.advance(); XCTAssertEqual(library.selectedID, first.id)
        let roundTrip = try JSONDecoder().decode(LibraryDocument.self, from: JSONEncoder().encode(library))
        XCTAssertEqual(try roundTrip.validated(), library)
    }
    func testRejectTraversalDuplicateIDsAndFutureVersion() throws {
        for path in ["../secret", "/tmp/a", "a//b", "a/../b", "a\\b", ""] { XCTAssertFalse(Scene.isSafeAssetPath(path)) }
        var library = LibraryDocument(); library.schemaVersion = 2
        XCTAssertThrowsError(try library.validated())
        library.schemaVersion = 1
        let scene = Scene(title: "A", movie: "a.mp4", poster: "a.png", duration: 1)
        library.scenes = [scene, scene]; XCTAssertThrowsError(try library.validated())
    }
    func testPlaybackPausesForEachBlockingCondition() {
        func play(paused: Bool = false, sleep: Bool = false, lid: Bool = false, visible: Bool = true,
                  lowPower: Bool = false, active: String? = nil) -> Bool {
            PlaybackPolicy.shouldPlay(enabled: true, paused: paused, sleeping: sleep, lidClosed: lid,
                visible: visible, lowPower: lowPower, pauseInLowPower: true,
                activeApplicationID: active, pauseApplicationIDs: ["com.example.game"])
        }
        XCTAssertTrue(play()); XCTAssertFalse(play(paused: true)); XCTAssertFalse(play(sleep: true))
        XCTAssertFalse(play(lid: true)); XCTAssertFalse(play(visible: false)); XCTAssertFalse(play(lowPower: true))
        XCTAssertFalse(play(active: "com.example.game")); XCTAssertTrue(play(active: "com.example.editor"))
    }
}
