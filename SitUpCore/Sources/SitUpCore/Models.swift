import Foundation

/// 一次久坐会话：坐下时刻 → 起身时刻（可空表示仍在坐）。
public struct SeatSession: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let sitAt: Date
    public var standAt: Date?
    public var snoozeCount: Int

    public init(id: UUID = UUID(), sitAt: Date, standAt: Date? = nil, snoozeCount: Int = 0) {
        self.id = id
        self.sitAt = sitAt
        self.standAt = standAt
        self.snoozeCount = snoozeCount
    }

    public var isActive: Bool {
        standAt == nil
    }

    /// 本次久坐时长；仍在坐时截止到 now。
    public func duration(at now: Date) -> TimeInterval {
        let end = standAt ?? now
        return max(0, end.timeIntervalSince(sitAt))
    }
}

public enum SitStatus: Equatable, Sendable {
    case idle
    case sitting(since: Date, due: Date)
    case overdue(since: Date, due: Date)
}
