import Foundation
import XCTest
@testable import SitUpCore

final class ReminderPlannerTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return value
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    func testDefaultPlanHasDuePlusThreeNags() {
        let engine = SitEngine(calendar: calendar)
        let settings = AppSettings()
        let sitAt = makeDate(2026, 3, 2, 9, 0)
        let session = SeatSession(sitAt: sitAt)

        let reminders = engine.reminders(for: session, settings: settings)

        XCTAssertEqual(reminders.map(\.kind), [.due, .nag(1), .nag(2), .nag(3)])
        XCTAssertEqual(reminders[0].fireDate, sitAt.addingTimeInterval(45 * 60))
        XCTAssertEqual(reminders[1].fireDate, sitAt.addingTimeInterval(50 * 60))
        XCTAssertEqual(reminders[2].fireDate, sitAt.addingTimeInterval(55 * 60))
        XCTAssertEqual(reminders[3].fireDate, sitAt.addingTimeInterval(60 * 60))
        XCTAssertTrue(reminders.allSatisfy { $0.id.hasPrefix(SitEngine.identifierPrefix) })
        XCTAssertEqual(Set(reminders.map(\.id)).count, reminders.count)
    }

    func testZeroNagsLeavesOnlyDueReminder() {
        var settings = AppSettings()
        settings.maxNags = 0
        let engine = SitEngine(calendar: calendar)
        let session = SeatSession(sitAt: makeDate(2026, 3, 2, 9, 0))

        let reminders = engine.reminders(for: session, settings: settings)

        XCTAssertEqual(reminders.count, 1)
        XCTAssertEqual(reminders.first?.kind, .due)
    }

    func testClosedSessionHasNoReminders() {
        let engine = SitEngine(calendar: calendar)
        let sitAt = makeDate(2026, 3, 2, 9, 0)
        let session = SeatSession(sitAt: sitAt, standAt: sitAt.addingTimeInterval(60))

        XCTAssertTrue(engine.reminders(for: session, settings: AppSettings()).isEmpty)
    }

    func testQuietHoursDropAllReminders() {
        var settings = AppSettings()
        settings.quietHoursEnabled = true
        settings.quietStartHour = 22
        settings.quietEndHour = 8
        let engine = SitEngine(calendar: calendar)

        let lateSession = SeatSession(sitAt: makeDate(2026, 3, 2, 23, 0))
        XCTAssertTrue(engine.reminders(for: lateSession, settings: settings).isEmpty)

        let eveningSession = SeatSession(sitAt: makeDate(2026, 3, 2, 20, 0))
        XCTAssertEqual(engine.reminders(for: eveningSession, settings: settings).count, 4)
    }

    func testQuietHoursBoundaries() {
        var settings = AppSettings()
        settings.quietHoursEnabled = true
        settings.quietStartHour = 22
        settings.quietEndHour = 8
        let engine = SitEngine(calendar: calendar)

        XCTAssertTrue(engine.isQuiet(at: makeDate(2026, 3, 2, 22, 0), settings: settings))
        XCTAssertTrue(engine.isQuiet(at: makeDate(2026, 3, 2, 7, 59), settings: settings))
        XCTAssertFalse(engine.isQuiet(at: makeDate(2026, 3, 2, 8, 0), settings: settings))
        XCTAssertFalse(engine.isQuiet(at: makeDate(2026, 3, 2, 21, 59), settings: settings))
    }

    func testStatusBoundaries() {
        let engine = SitEngine(calendar: calendar)
        let settings = AppSettings()
        let sitAt = makeDate(2026, 3, 2, 9, 0)
        let due = sitAt.addingTimeInterval(45 * 60)
        let session = SeatSession(sitAt: sitAt)

        XCTAssertEqual(engine.status(session: session, now: sitAt, settings: settings), .sitting(since: sitAt, due: due))
        XCTAssertEqual(
            engine.status(session: session, now: due.addingTimeInterval(-1), settings: settings),
            .sitting(since: sitAt, due: due)
        )
        XCTAssertEqual(engine.status(session: session, now: due, settings: settings), .overdue(since: sitAt, due: due))
        XCTAssertEqual(engine.status(session: nil, now: due, settings: settings), .idle)
    }

    func testSnoozeReminderIsFiveMinutesLater() {
        let engine = SitEngine(calendar: calendar)
        let now = makeDate(2026, 3, 2, 9, 45)
        let sessionID = UUID()

        let spec = engine.snoozeReminder(sessionID: sessionID, from: now, settings: AppSettings())

        XCTAssertNotNil(spec)
        XCTAssertEqual(spec?.fireDate, now.addingTimeInterval(300))
        XCTAssertEqual(spec?.kind, .snooze)
        XCTAssertEqual(spec?.id, "situp.\(sessionID.uuidString).snooze")
    }
}

final class SettingsTests: XCTestCase {
    func testDefaultValues() {
        let settings = AppSettings()
        XCTAssertEqual(settings.sitDurationMinutes, 45)
        XCTAssertEqual(settings.nagIntervalMinutes, 5)
        XCTAssertEqual(settings.maxNags, 3)
        XCTAssertEqual(settings.sitDuration, 45 * 60)
    }

    func testDecodingClampsOutOfRangeValues() throws {
        let json = """
        {"sitDurationMinutes": 5, "nagIntervalMinutes": 999, "maxNags": -3, "quietStartHour": 30, "quietEndHour": -1}
        """.data(using: .utf8)!

        let settings = try JSONDecoder().decode(AppSettings.self, from: json)

        XCTAssertEqual(settings.sitDurationMinutes, 15)
        XCTAssertEqual(settings.nagIntervalMinutes, 60)
        XCTAssertEqual(settings.maxNags, 0)
        XCTAssertEqual(settings.quietStartHour, 23)
        XCTAssertEqual(settings.quietEndHour, 0)
    }

    func testEncodingRoundTrip() throws {
        var settings = AppSettings()
        settings.sitDurationMinutes = 60
        settings.quietHoursEnabled = true
        settings.quietStartHour = 23
        settings.quietEndHour = 7

        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(AppSettings.self, from: data)

        XCTAssertEqual(decoded, settings)
    }
}
