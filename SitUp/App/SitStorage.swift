import Foundation
import SitUpCore

/// 进程内唯一的线程安全状态门面：通知回调可能在后台线程，UI 在主线程。
final class SitStorage {
    static let shared = SitStorage()

    private let lock = NSLock()
    private let store: JSONSessionStore
    private var cachedState: StoredState

    init(store: JSONSessionStore = JSONSessionStore()) {
        self.store = store
        self.cachedState = store.load()
    }

    func read() -> StoredState {
        lock.lock()
        defer { lock.unlock() }
        return cachedState
    }

    @discardableResult
    func update(_ mutate: (inout StoredState) -> Void) -> StoredState {
        lock.lock()
        defer { lock.unlock() }
        mutate(&cachedState)
        store.save(cachedState)
        cachedState = store.load()
        return cachedState
    }
}
