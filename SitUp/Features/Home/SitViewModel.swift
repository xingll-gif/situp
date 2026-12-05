import Combine
import Foundation
import UserNotifications
import SitUpCore

final class SitViewModel: ObservableObject {
    static let shared = SitViewModel()

    @Published private(set) var state: StoredState
    @Published private(set) var settings: AppSettings
    @Published private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published var isOnboardingPresented: Bool
    @Published var errorMessage: String?

    private let storage: SitStorage
    private let settingsStore: SettingsStore
    private let coordinator: NotificationCoordinator
    private let engine = SitEngine()
    private let onboardingKey = "situp.onboarding.seen"
    private var stateObserver: NSObjectProtocol?

    private init(
        storage: SitStorage = .shared,
        settingsStore: SettingsStore = .shared,
        coordinator: NotificationCoordinator = .shared
    ) {
        self.storage = storage
        self.settingsStore = settingsStore
        self.coordinator = coordinator
        self.state = storage.read()
        self.settings = settingsStore.read()
        self.isOnboardingPresented = !UserDefaults.standard.bool(forKey: "situp.onboarding.seen")
        self.stateObserver = NotificationCenter.default.addObserver(
            forName: NotificationCoordinator.stateDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.reload()
        }
    }

    // MARK: - 派生状态

    var currentSession: SeatSession? { state.currentSession }

    var isSitting: Bool { currentSession?.isActive == true }

    var todaySummary: DaySummary {
        StatsCalculator().summary(for: Date(), sessions: state.sessions, now: Date())
    }

    var weekSummaries: [DaySummary] {
        StatsCalculator().recentDays(7, ending: Date(), sessions: state.sessions, now: Date())
    }

    var recentSessions: [SeatSession] {
        state.sessions.sorted { $0.sitAt > $1.sitAt }
    }

    func status(at date: Date) -> SitStatus {
        engine.status(session: currentSession, now: date, settings: settings)
    }

    // MARK: - 动作

    func sitDown() {
        let now = Date()
        storage.update { state in
            state.startSitting(at: now)
        }
        reload()
        coordinator.reschedule(state: state, settings: settings)

        Task {
            if authorizationStatus == .notDetermined {
                let status = await coordinator.requestAuthorization()
                await MainActor.run {
                    self.authorizationStatus = status
                }
            }
            coordinator.reschedule(state: state, settings: settings)
        }
    }

    func standUp() {
        storage.update { state in
            state.endSitting(at: Date())
        }
        coordinator.cancelAll()
        reload()
    }

    func sceneActivated() {
        reload()
        let latestSettings = settingsStore.read()
        if latestSettings != settings {
            settings = latestSettings
        }
        coordinator.reschedule(state: state, settings: settings)
        Task {
            let status = await coordinator.currentStatus()
            await MainActor.run {
                self.authorizationStatus = status
            }
        }
    }

    func updateSettings(_ transform: (inout AppSettings) -> Void) {
        var updated = settings
        transform(&updated)
        settings = updated.clamped()
        settingsStore.write(settings)
        coordinator.reschedule(state: state, settings: settings)
    }

    func requestNotificationPermission() async {
        let status = await coordinator.requestAuthorization()
        await MainActor.run {
            self.authorizationStatus = status
        }
    }

    func dismissOnboarding() {
        UserDefaults.standard.set(true, forKey: onboardingKey)
        isOnboardingPresented = false
        Task {
            await requestNotificationPermission()
        }
    }

    func sendTestNotification() {
        coordinator.scheduleTestNotification()
    }

    // MARK: - 备份

    private struct Backup: Codable {
        var schemaVersion: Int
        var exportedAt: Date
        var settings: AppSettings
        var state: StoredState
    }

    func makeBackupData() -> Data? {
        let backup = Backup(
            schemaVersion: StoredState.currentSchemaVersion,
            exportedAt: Date(),
            settings: settings,
            state: state
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(backup)
    }

    func importBackup(_ data: Data) {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            let backup = try decoder.decode(Backup.self, from: data)
            guard backup.schemaVersion == StoredState.currentSchemaVersion else {
                errorMessage = "导入失败：备份版本不受支持"
                return
            }
            storage.update { state in
                state = backup.state
            }
            settings = backup.settings.clamped()
            settingsStore.write(settings)
            reload()
            coordinator.reschedule(state: state, settings: settings)
        } catch {
            errorMessage = "导入失败：文件不是有效的备份"
        }
    }

    func resetAll() {
        storage.update { state in
            state = StoredState()
        }
        coordinator.cancelAll()
        reload()
    }

    // MARK: - 内部

    private func reload() {
        state = storage.read()
    }
}
