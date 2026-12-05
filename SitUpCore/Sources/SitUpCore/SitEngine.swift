import Foundation

public enum ReminderKind: Equatable, Sendable {
    case due
    case nag(Int)
    case snooze

    public var identifierSuffix: String {
        switch self {
        case .due:
            return "due"
        case .nag(let index):
            return "nag.\(index)"
        case .snooze:
            return "snooze"
        }
    }
}

public struct ReminderSpec: Identifiable, Equatable, Sendable {
    public let id: String
    public let sessionID: UUID
    public let kind: ReminderKind
    public let fireDate: Date

    public init(sessionID: UUID, kind: ReminderKind, fireDate: Date) {
        self.sessionID = sessionID
        self.kind = kind
        self.fireDate = fireDate
        self.id = "\(SitEngine.identifierPrefix)\(sessionID.uuidString).\(kind.identifierSuffix)"
    }
}

/// 纯逻辑：由「当前会话 + 设置 + 当前时间」推导状态与需要预约的通知。
public struct SitEngine {
    public static let identifierPrefix = "situp."
    public static let snoozeInterval: TimeInterval = 5 * 60

    public var calendar: Calendar

    public init(calendar: Calendar = .autoupdatingCurrent) {
        self.calendar = calendar
    }

    public func dueDate(for session: SeatSession, settings: AppSettings) -> Date {
        session.sitAt.addingTimeInterval(settings.sitDuration)
    }

    public func status(session: SeatSession?, now: Date, settings: AppSettings) -> SitStatus {
        guard let session = session, session.isActive else { return .idle }
        let due = dueDate(for: session, settings: settings)
        if now < due {
            return .sitting(since: session.sitAt, due: due)
        }
        return .overdue(since: session.sitAt, due: due)
    }

    /// 需要为该会话预约的全部提醒（已按时间排序）；落在免打扰时段的会被去掉。
    public func reminders(for session: SeatSession, settings: AppSettings) -> [ReminderSpec] {
        guard session.isActive else { return [] }
        let due = dueDate(for: session, settings: settings)
        var specs: [ReminderSpec] = []
        if !isQuiet(at: due, settings: settings) {
            specs.append(ReminderSpec(sessionID: session.id, kind: .due, fireDate: due))
        }
        if settings.maxNags > 0 {
            for index in 1...settings.maxNags {
                let fireDate = due.addingTimeInterval(Double(index) * settings.nagInterval)
                guard !isQuiet(at: fireDate, settings: settings) else { continue }
                specs.append(ReminderSpec(sessionID: session.id, kind: .nag(index), fireDate: fireDate))
            }
        }
        return specs.sorted { lhs, rhs in
            if lhs.fireDate == rhs.fireDate { return lhs.id < rhs.id }
            return lhs.fireDate < rhs.fireDate
        }
    }

    /// 用户主动延后：固定 5 分钟后再提醒一次（不受免打扰限制）。
    public func snoozeReminder(sessionID: UUID, from now: Date, settings: AppSettings) -> ReminderSpec? {
        _ = settings
        return ReminderSpec(
            sessionID: sessionID,
            kind: .snooze,
            fireDate: now.addingTimeInterval(Self.snoozeInterval)
        )
    }

    public func isQuiet(at date: Date, settings: AppSettings) -> Bool {
        guard settings.quietHoursEnabled else { return false }
        let hour = calendar.component(.hour, from: date)
        let start = settings.quietStartHour
        let end = settings.quietEndHour
        if start == end { return false }
        if start < end {
            return hour >= start && hour < end
        }
        return hour >= start || hour < end
    }
}
