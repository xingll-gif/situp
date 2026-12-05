import Foundation

/// 落盘的全部状态。schemaVersion 用于未来升级。
public struct StoredState: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var currentSessionId: UUID?
    public var sessions: [SeatSession]

    public init(
        schemaVersion: Int = StoredState.currentSchemaVersion,
        currentSessionId: UUID? = nil,
        sessions: [SeatSession] = []
    ) {
        self.schemaVersion = schemaVersion
        self.currentSessionId = currentSessionId
        self.sessions = sessions
    }

    public var currentSession: SeatSession? {
        guard let id = currentSessionId else { return nil }
        return sessions.first { $0.id == id }
    }

    @discardableResult
    public mutating func startSitting(at date: Date) -> SeatSession {
        if let active = currentSession, active.isActive {
            return active
        }
        let session = SeatSession(sitAt: date)
        sessions.append(session)
        currentSessionId = session.id
        return session
    }

    @discardableResult
    public mutating func endSitting(at date: Date) -> SeatSession? {
        guard let id = currentSessionId,
              let index = sessions.firstIndex(where: { $0.id == id }),
              sessions[index].isActive else {
            return nil
        }
        sessions[index].standAt = max(date, sessions[index].sitAt)
        currentSessionId = nil
        return sessions[index]
    }

    public mutating func recordSnooze() {
        guard let id = currentSessionId,
              let index = sessions.firstIndex(where: { $0.id == id }) else {
            return
        }
        sessions[index].snoozeCount += 1
    }

    /// 修复异常数据：排序、同一时刻至多一个进行中的会话。
    public mutating func normalize() {
        sessions.sort { $0.sitAt < $1.sitAt }

        let activeSessions = sessions.filter(\.isActive)
        if let id = currentSessionId, !activeSessions.contains(where: { $0.id == id }) {
            currentSessionId = nil
        }
        if currentSessionId == nil, let latestActive = activeSessions.last {
            currentSessionId = latestActive.id
        }
        if let id = currentSessionId {
            for index in sessions.indices where sessions[index].isActive && sessions[index].id != id {
                sessions[index].standAt = sessions[index].sitAt
            }
        }
    }
}
