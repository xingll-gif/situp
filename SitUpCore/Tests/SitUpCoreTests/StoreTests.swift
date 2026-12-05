import Foundation
import XCTest
@testable import SitUpCore

final class JSONSessionStoreTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return value
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    private func makeTemporaryDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("SitUpTests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    func testRoundTripKeepsActiveSession() {
        let directory = makeTemporaryDirectory()
        let now = makeDate(2026, 3, 2, 10, 0)
        let store = JSONSessionStore(directory: directory, now: { now })
        var state = StoredState()
        state.startSitting(at: makeDate(2026, 3, 2, 9, 0))
        state.sessions[0].snoozeCount = 2

        store.save(state)
        let loaded = JSONSessionStore(directory: directory, now: { now }).load()

        XCTAssertEqual(loaded.sessions.count, 1)
        XCTAssertEqual(loaded.currentSession?.sitAt, makeDate(2026, 3, 2, 9, 0))
        XCTAssertEqual(loaded.currentSession?.snoozeCount, 2)
        XCTAssertEqual(loaded.schemaVersion, StoredState.currentSchemaVersion)
    }

    func testCorruptFileFallsBackToEmptyState() {
        let directory = makeTemporaryDirectory()
        let now = makeDate(2026, 3, 2, 10, 0)
        let store = JSONSessionStore(directory: directory, now: { now })
        try? Data("this is not json".utf8).write(to: store.fileURL)

        let loaded = store.load()

        XCTAssertEqual(loaded.sessions.count, 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: store.fileURL.path))
        let backups = try? FileManager.default.contentsOfDirectory(atPath: directory.path)
            .filter { $0.hasPrefix("situp-state.corrupt-") }
        XCTAssertEqual(backups?.count, 1)
    }

    func testPruningRemovesOldSessionsButKeepsActiveOne() {
        let directory = makeTemporaryDirectory()
        let now = makeDate(2026, 3, 2, 10, 0)
        let store = JSONSessionStore(directory: directory, now: { now }, retentionDays: 30)
        var state = StoredState()
        state.sessions = [
            SeatSession(sitAt: makeDate(2025, 1, 1, 9, 0), standAt: makeDate(2025, 1, 1, 9, 30)),
            SeatSession(sitAt: makeDate(2026, 2, 28, 9, 0), standAt: makeDate(2026, 2, 28, 9, 30)),
            SeatSession(sitAt: makeDate(2025, 1, 1, 10, 0))
        ]
        state.currentSessionId = state.sessions[2].id

        store.save(state)
        let loaded = JSONSessionStore(directory: directory, now: { now }, retentionDays: 30).load()

        XCTAssertEqual(loaded.sessions.count, 2)
        XCTAssertEqual(loaded.currentSession?.isActive, true)
        XCTAssertEqual(loaded.sessions.first?.sitAt, makeDate(2026, 2, 28, 9, 0))
    }

    func testMissingFileReturnsEmptyState() {
        let directory = makeTemporaryDirectory()
        let store = JSONSessionStore(directory: directory, now: { Date() })
        XCTAssertEqual(store.load(), StoredState())
    }
}
