import Foundation
import UserNotifications
import SitUpCore

/// 本地通知的注册、预约、取消与动作处理。
final class NotificationCoordinator {
    static let shared = NotificationCoordinator()

    static let categoryIdentifier = "SITUP_DUE"
    static let standUpActionIdentifier = "STAND_UP"
    static let snoozeActionIdentifier = "SNOOZE"
    static let testIdentifierPrefix = "situp.test."
    static let stateDidChangeNotification = Notification.Name("situp.stateDidChange")

    private let center = UNUserNotificationCenter.current()
    private let engine = SitEngine()
    private let storage = SitStorage.shared
    private let settingsStore = SettingsStore.shared

    private init() {}

    func registerCategories() {
        let standUp = UNNotificationAction(
            identifier: Self.standUpActionIdentifier,
            title: "我起来了",
            options: []
        )
        let snooze = UNNotificationAction(
            identifier: Self.snoozeActionIdentifier,
            title: "5 分钟后再提醒",
            options: []
        )
        let category = UNNotificationCategory(
            identifier: Self.categoryIdentifier,
            actions: [standUp, snooze],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([category])
    }

    func currentStatus() async -> UNAuthorizationStatus {
        let settings = await center.notificationSettings()
        return settings.authorizationStatus
    }

    func requestAuthorization() async -> UNAuthorizationStatus {
        do {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
        } catch {
            // 忽略错误，最终状态以系统查询为准
        }
        return await currentStatus()
    }

    /// 幂等：清掉旧的 situp.* 通知，再按当前会话预约未来的提醒。
    func reschedule(state: StoredState, settings: AppSettings) {
        center.getPendingNotificationRequests { [weak self] pending in
            guard let self = self else { return }
            self.remove(notificationRequests: pending)
            guard let session = state.currentSession, session.isActive else { return }
            let now = Date()
            for spec in self.engine.reminders(for: session, settings: settings) where spec.fireDate > now {
                self.add(spec: spec, settings: settings)
            }
        }
    }

    func cancelAll() {
        center.getPendingNotificationRequests { [weak self] pending in
            guard let self = self else { return }
            self.remove(notificationRequests: pending)
        }
    }

    func scheduleSnooze(for session: SeatSession, settings: AppSettings) {
        center.getPendingNotificationRequests { [weak self] pending in
            guard let self = self else { return }
            self.remove(notificationRequests: pending)
            guard let spec = self.engine.snoozeReminder(sessionID: session.id, from: Date(), settings: settings) else {
                return
            }
            self.add(spec: spec, settings: settings)
        }
    }

    func scheduleTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "测试通知"
        content.body = "通知工作正常，到点后会在这里提醒你起身。"
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
        let request = UNNotificationRequest(
            identifier: Self.testIdentifierPrefix + UUID().uuidString,
            content: content,
            trigger: trigger
        )
        center.add(request)
    }

    /// 处理锁屏通知上的按钮（App 可能被后台唤醒）。
    func handle(response: UNNotificationResponse) {
        guard let raw = response.notification.request.content.userInfo["sessionID"] as? String,
              let sessionID = UUID(uuidString: raw) else {
            return
        }

        switch response.actionIdentifier {
        case Self.standUpActionIdentifier:
            let state = storage.update { state in
                state.endSitting(at: Date())
            }
            reschedule(state: state, settings: settingsStore.read())

        case Self.snoozeActionIdentifier:
            guard let current = storage.read().currentSession,
                  current.id == sessionID,
                  current.isActive else {
                return
            }
            storage.update { state in
                state.recordSnooze()
            }
            scheduleSnooze(for: current, settings: settingsStore.read())

        default:
            break
        }

        NotificationCenter.default.post(name: Self.stateDidChangeNotification, object: nil)
    }

    private func remove(notificationRequests: [UNNotificationRequest]) {
        let identifiers = notificationRequests
            .map(\.identifier)
            .filter { $0.hasPrefix(SitEngine.identifierPrefix) || $0.hasPrefix(Self.testIdentifierPrefix) }
        guard !identifiers.isEmpty else { return }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    private func add(spec: ReminderSpec, settings: AppSettings) {
        let content = UNMutableNotificationContent()
        switch spec.kind {
        case .due:
            content.title = "该起来活动了"
            content.body = "已经坐了 \(settings.sitDurationMinutes) 分钟，起来走两步、喝口水。"
        case .nag(let index):
            content.title = "还在坐着？"
            content.body = "已经提醒第 \(index + 1) 次了，起来打卡一下吧。"
        case .snooze:
            content.title = "该起来活动了"
            content.body = "5 分钟到了，起身打卡吧。"
        }

        content.sound = settings.soundEnabled ? UNNotificationSound.default : nil
        content.categoryIdentifier = Self.categoryIdentifier
        content.interruptionLevel = .timeSensitive
        content.threadIdentifier = spec.sessionID.uuidString
        content.userInfo = ["sessionID": spec.sessionID.uuidString]

        let interval = max(1, spec.fireDate.timeIntervalSince(Date()))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: spec.id, content: content, trigger: trigger)
        center.add(request)
    }
}
