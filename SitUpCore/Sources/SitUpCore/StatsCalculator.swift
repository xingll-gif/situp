import Foundation

public struct DaySummary: Equatable, Sendable, Identifiable {
    public var id: Date { day }
    public let day: Date
    public let seatedDuration: TimeInterval
    public let sessionCount: Int
    public let standCount: Int
    public let longestSession: TimeInterval

    public init(
        day: Date,
        seatedDuration: TimeInterval = 0,
        sessionCount: Int = 0,
        standCount: Int = 0,
        longestSession: TimeInterval = 0
    ) {
        self.day = day
        self.seatedDuration = seatedDuration
        self.sessionCount = sessionCount
        self.standCount = standCount
        self.longestSession = longestSession
    }
}

public struct StatsCalculator {
    public var calendar: Calendar

    public init(calendar: Calendar = .autoupdatingCurrent) {
        self.calendar = calendar
    }

    /// 统计某一天：坐姿时长按与会话的重叠部分计算（跨午夜会话自动分摊）。
    public func summary(for day: Date, sessions: [SeatSession], now: Date) -> DaySummary {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else {
            return DaySummary(day: start)
        }
        var seated: TimeInterval = 0
        var startedCount = 0
        var longest: TimeInterval = 0

        for session in sessions {
            let sessionEnd = min(session.standAt ?? now, now)
            if session.sitAt >= start && session.sitAt < end {
                startedCount += 1
                longest = max(longest, max(0, sessionEnd.timeIntervalSince(session.sitAt)))
            }
            let from = max(session.sitAt, start)
            let to = min(sessionEnd, end)
            if to > from {
                seated += to.timeIntervalSince(from)
            }
        }

        let standCount = sessions.filter { session in
            guard let standAt = session.standAt else { return false }
            return standAt >= start && standAt < end
        }.count

        return DaySummary(
            day: start,
            seatedDuration: seated,
            sessionCount: startedCount,
            standCount: standCount,
            longestSession: longest
        )
    }

    /// 最近 count 天（从 day 往前数，含当天），按时间从旧到新返回。
    public func recentDays(_ count: Int, ending day: Date, sessions: [SeatSession], now: Date) -> [DaySummary] {
        let end = calendar.startOfDay(for: day)
        let safeCount = max(count, 0)
        var result: [DaySummary] = []
        for offset in stride(from: safeCount - 1, through: 0, by: -1) {
            guard let target = calendar.date(byAdding: .day, value: -offset, to: end) else { continue }
            result.append(summary(for: target, sessions: sessions, now: now))
        }
        return result
    }
}
