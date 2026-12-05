import Foundation
import XCTest
@testable import SitUpCore

final class StatsCalculatorTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return value
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    func testCrossMidnightSessionSplitsBetweenDays() {
        let sitAt = makeDate(2026, 3, 2, 23, 30)
        let standAt = makeDate(2026, 3, 3, 0, 30)
        let sessions = [SeatSession(sitAt: sitAt, standAt: standAt)]
        let calculator = StatsCalculator(calendar: calendar)

        let dayOne = calculator.summary(for: sitAt, sessions: sessions, now: standAt)
        let dayTwo = calculator.summary(for: standAt, sessions: sessions, now: standAt)

        XCTAssertEqual(dayOne.seatedDuration, 30 * 60)
        XCTAssertEqual(dayOne.sessionCount, 1)
        XCTAssertEqual(dayOne.standCount, 0)
        XCTAssertEqual(dayTwo.seatedDuration, 30 * 60)
        XCTAssertEqual(dayTwo.sessionCount, 0)
        XCTAssertEqual(dayTwo.standCount, 1)
    }

    func testActiveSessionIsCappedAtNow() {
        let sitAt = makeDate(2026, 3, 2, 9, 0)
        let sessions = [SeatSession(sitAt: sitAt)]
        let calculator = StatsCalculator(calendar: calendar)

        let early = calculator.summary(for: sitAt, sessions: sessions, now: sitAt.addingTimeInterval(30 * 60))
        let later = calculator.summary(for: sitAt, sessions: sessions, now: sitAt.addingTimeInterval(90 * 60))

        XCTAssertEqual(early.seatedDuration, 30 * 60)
        XCTAssertEqual(later.seatedDuration, 90 * 60)
        XCTAssertEqual(later.longestSession, 90 * 60)
    }

    func testStandCountUsesStandDate() {
        let sitAt = makeDate(2026, 3, 2, 9, 0)
        let standAt = makeDate(2026, 3, 2, 9, 40)
        let sessions = [SeatSession(sitAt: sitAt, standAt: standAt)]
        let calculator = StatsCalculator(calendar: calendar)

        let summary = calculator.summary(for: sitAt, sessions: sessions, now: standAt)

        XCTAssertEqual(summary.sessionCount, 1)
        XCTAssertEqual(summary.standCount, 1)
        XCTAssertEqual(summary.longestSession, 40 * 60)
    }

    func testRecentDaysAreOrderedAndZeroFilled() {
        let today = makeDate(2026, 3, 2, 15, 0)
        let sessions = [SeatSession(sitAt: makeDate(2026, 3, 2, 9, 0), standAt: makeDate(2026, 3, 2, 9, 30))]
        let calculator = StatsCalculator(calendar: calendar)

        let days = calculator.recentDays(7, ending: today, sessions: sessions, now: today)

        XCTAssertEqual(days.count, 7)
        XCTAssertEqual(days.last?.day, calendar.startOfDay(for: today))
        XCTAssertEqual(days.last?.seatedDuration, 30 * 60)
        XCTAssertEqual(days.first?.day, calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: today)))
        XCTAssertEqual(days.first?.seatedDuration, 0)
    }
}

final class StoredStateTests: XCTestCase {
    private var calendar: Calendar {
        var value = Calendar(identifier: .gregorian)
        value.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return value
    }

    private func makeDate(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    func testStartAndEndSitting() {
        var state = StoredState()
        let first = state.startSitting(at: makeDate(2026, 3, 2, 9, 0))
        let repeated = state.startSitting(at: makeDate(2026, 3, 2, 9, 10))

        XCTAssertEqual(first.id, repeated.id)
        XCTAssertEqual(state.sessions.count, 1)
        XCTAssertEqual(state.currentSessionId, first.id)

        let ended = state.endSitting(at: makeDate(2026, 3, 2, 9, 45))
        XCTAssertEqual(ended?.standAt, makeDate(2026, 3, 2, 9, 45))
        XCTAssertNil(state.currentSessionId)
        XCTAssertEqual(state.sessions.count, 1)
    }

    func testNormalizePicksLatestActiveSessionAndClosesOthers() {
        let older = SeatSession(sitAt: makeDate(2026, 3, 2, 8, 0))
        let newer = SeatSession(sitAt: makeDate(2026, 3, 2, 9, 0))
        var state = StoredState(currentSessionId: nil, sessions: [newer, older])

        state.normalize()

        XCTAssertEqual(state.currentSessionId, newer.id)
        XCTAssertEqual(state.sessions.count, 2)
        XCTAssertEqual(state.sessions.filter(\.isActive).count, 1)
    }

    func testNormalizeClearsMissingCurrentSessionWhenNoActiveSessionLeft() {
        let closed = SeatSession(
            sitAt: makeDate(2026, 3, 2, 9, 0),
            standAt: makeDate(2026, 3, 2, 9, 30)
        )
        var state = StoredState(currentSessionId: UUID(), sessions: [closed])

        state.normalize()

        XCTAssertNil(state.currentSessionId)
    }

    func testNormalizeAdoptsActiveSessionWhenCurrentIdIsMissing() {
        let active = SeatSession(sitAt: makeDate(2026, 3, 2, 9, 0))
        var state = StoredState(currentSessionId: UUID(), sessions: [active])

        state.normalize()

        XCTAssertEqual(state.currentSessionId, active.id)
    }
}
