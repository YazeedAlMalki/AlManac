import Foundation

public struct SyncOutcome: Sendable, Hashable {
    public let counts: HealthApplyCounts
    public let advancedTo: [UInt8]?
    /// The provider said more changes are waiting past `advancedTo`.
    public var hasMore: Bool = false
}

/// One incremental sync, with the property that matters: **the imported rows
/// and the cursor advance commit together.**
///
/// The read from the provider happens outside the transaction; only the write
/// is inside it. If the write throws, the transaction rolls back and the anchor
/// keeps its previous value, so the next run re-reads the same range. An anchor
/// that advanced past rows that were never persisted would skip them for good.
///
/// **Give it a connection nobody else writes through** (`separateConnection()`),
/// and build `writer` on that same one. A write that opens no transaction joins
/// the page being written on its connection, and is undone with it if it fails.
public struct HealthSyncService: Sendable {
    private let db: Database
    private let provider: any HealthProvider
    private let anchors: SyncAnchorStore
    private let writer: any HealthSampleWriting
    private let healthDomain: HealthDomain
    private let anchorKey: String

    public init(db: Database, provider: any HealthProvider, writer: any HealthSampleWriting,
                healthDomain: HealthDomain = .bodyMass, clock: any Clock = SystemClock(),
                anchorKey: String? = nil) {
        self.db = db
        self.provider = provider
        self.writer = writer
        self.healthDomain = healthDomain
        self.anchors = SyncAnchorStore(db: db, clock: clock)
        self.anchorKey = anchorKey ?? healthDomain.rawValue
    }

    public func currentAnchor() throws -> [UInt8]? {
        try anchors.load(anchorKey)?.token
    }

    @discardableResult
    public func syncOnce() async throws -> SyncOutcome {
        let previous = try anchors.load(anchorKey)?.token
        let changeSet = try await provider.changes(in: healthDomain, since: previous)
        do {
            return try db.transaction {
                let counts = try writer.apply(changeSet, in: db)
                try anchors.save(domain: anchorKey, token: changeSet.nextAnchor)
                return SyncOutcome(counts: counts, advancedTo: changeSet.nextAnchor,
                                   hasMore: changeSet.hasMore)
            }
        } catch {
            // The rows and the advance both rolled back. Record why, without
            // clearing the last good anchor.
            try? anchors.recordFailure(domain: anchorKey, message: String(describing: error))
            throw error
        }
    }

    /// The default ceiling on pages per call. With the iOS provider's page
    /// size that is far more than a normal foreground ever needs; it exists so
    /// a provider that keeps saying "more" cannot keep one call running.
    public static let defaultMaxPages = 100

    /// How long the file is left free between two pages, in nanoseconds.
    ///
    /// A write waiting on another connection does not queue: SQLite looks again
    /// after a delay that grows to 0.1 s (`sqliteDefaultBusyCallback`). A gap
    /// longer than that is always seen, so an entry saved on a screen waits for
    /// the page in progress and never for the whole import. It costs a full
    /// `defaultMaxPages` run 12 seconds, and an ordinary foreground nothing.
    static let pauseBetweenPages: UInt64 = 120_000_000

    /// Reads and commits page after page until the provider is caught up.
    ///
    /// **Why pages.** The first import on a phone is years of samples. Read as
    /// one change set it was held in memory whole and written in a single
    /// transaction, and every screen's read waited behind that transaction on
    /// the connection they shared — the app froze (owner, iPhone 16, 2026-11-30).
    /// Each page here is its own `syncOnce`: its rows and its anchor commit
    /// together, so the invariant above holds page by page, a failure keeps
    /// the pages before it, and the file is free between pages.
    ///
    /// Stops at the first page that is not marked `hasMore`, at a page whose
    /// anchor did not move (a stuck provider would otherwise spin), or after
    /// `maxPages`; whatever is left is read by the next call. A failed page
    /// throws, exactly as `syncOnce` does.
    @discardableResult
    public func syncUntilCaughtUp(maxPages: Int = HealthSyncService.defaultMaxPages) async throws -> [SyncOutcome] {
        var outcomes: [SyncOutcome] = []
        var previous = try currentAnchor()
        while outcomes.count < max(1, maxPages) {
            let outcome = try await syncOnce()
            outcomes.append(outcome)
            guard outcome.hasMore, outcome.advancedTo != previous else { break }
            previous = outcome.advancedTo
            try? await Task.sleep(nanoseconds: Self.pauseBetweenPages)
        }
        return outcomes
    }
}
