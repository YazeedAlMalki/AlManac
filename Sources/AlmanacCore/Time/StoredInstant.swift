import Foundation

/// Instants as the sleep and readiness tables store them: UTC, whole seconds,
/// `2026-02-11T07:00:00Z`.
///
/// Building an `ISO8601DateFormatter` costs far more than using one. Built once
/// per date, inside the sync's transaction, it was nearly all of the time the
/// app spent frozen after weeks away (0x8BADF00D, 2026-12-28).
///
/// One formatter for the process, behind a lock: a sync and the main thread
/// both format dates, and `ISO8601DateFormatter` does not promise to be safe
/// from two threads at once. The lock is held for one conversion.
enum StoredInstant {
    private static let lock = NSLock()
    private static let formatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func text(_ date: Date) -> String {
        lock.lock(); defer { lock.unlock() }
        return formatter.string(from: date)
    }

    static func date(_ text: String) -> Date? {
        lock.lock(); defer { lock.unlock() }
        return formatter.date(from: text)
    }
}
