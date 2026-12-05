import Foundation

public protocol SessionStore: AnyObject {
    func load() -> StoredState
    func save(_ state: StoredState)
}

/// 把状态存成单个 JSON 文件；坏文件自动旁路重命名为 *.corrupt-*.json 后返回空状态。
public final class JSONSessionStore: SessionStore {
    public let fileURL: URL

    private let now: () -> Date
    private let retentionDays: Int
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder
    private let fileManager: FileManager

    public init(
        directory: URL? = nil,
        now: @escaping () -> Date = Date.init,
        retentionDays: Int = 365,
        fileManager: FileManager = .default
    ) {
        let resolvedDirectory = directory ?? Self.defaultDirectory(fileManager: fileManager)
        self.fileManager = fileManager
        self.fileURL = resolvedDirectory.appendingPathComponent("situp-state.json")
        self.now = now
        self.retentionDays = retentionDays

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        self.encoder = encoder

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder

        try? fileManager.createDirectory(at: resolvedDirectory, withIntermediateDirectories: true)
    }

    public static func defaultDirectory(fileManager: FileManager = .default) -> URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        return base.appendingPathComponent("SitUp", isDirectory: true)
    }

    public func load() -> StoredState {
        guard let data = try? Data(contentsOf: fileURL) else {
            return StoredState()
        }
        do {
            var state = try decoder.decode(StoredState.self, from: data)
            guard state.schemaVersion == StoredState.currentSchemaVersion else {
                return StoredState()
            }
            state.normalize()
            return state
        } catch {
            let backupName = "situp-state.corrupt-\(Int(now().timeIntervalSince1970)).json"
            let backupURL = fileURL.deletingLastPathComponent().appendingPathComponent(backupName)
            try? fileManager.moveItem(at: fileURL, to: backupURL)
            return StoredState()
        }
    }

    public func save(_ state: StoredState) {
        var copy = state
        copy.normalize()
        copy.sessions = pruned(copy.sessions)
        guard let data = try? encoder.encode(copy) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    private func pruned(_ sessions: [SeatSession]) -> [SeatSession] {
        let cutoff = now().addingTimeInterval(-Double(retentionDays) * 24 * 60 * 60)
        let kept = sessions.filter { $0.isActive || $0.sitAt >= cutoff }
        return Array(kept.suffix(5000))
    }
}
