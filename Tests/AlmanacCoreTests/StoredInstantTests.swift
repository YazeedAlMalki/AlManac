import XCTest
@testable import AlmanacCore

/// `StoredInstant` replaced a formatter built per date. Rows written before and
/// after it sit in the same columns and are compared as text, so it must agree
/// with a freshly built formatter on everything, including what it refuses.
final class StoredInstantTests: XCTestCase {

    private func fresh() -> ISO8601DateFormatter {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }

    func testWritesWhatAFreshFormatterWrites() {
        for seconds in [0, 0.4, 0.5, 0.999, -0.5, -86_400.25, 1_772_000_000, 1_772_000_000.5, 4_102_444_799.999] {
            let date = Date(timeIntervalSince1970: seconds)
            XCTAssertEqual(StoredInstant.text(date), fresh().string(from: date), "\(seconds)")
        }
        XCTAssertEqual(StoredInstant.text(Date(timeIntervalSince1970: 1_772_000_000)), "2026-02-25T06:13:20Z")
    }

    func testReadsWhatAFreshFormatterReads() {
        for text in ["2026-02-11T07:00:00Z", "2026-02-11T10:00:00+03:00", "2026-02-11T07:00:00.500Z",
                     "2026-02-11", "2026-02-11 07:00:00", "", "not a date"] {
            XCTAssertEqual(StoredInstant.date(text), fresh().date(from: text), text)
        }
        XCTAssertEqual(StoredInstant.date("2026-02-25T06:13:20Z"), Date(timeIntervalSince1970: 1_772_000_000))
    }

    /// A sync writes dates while the main thread reads them.
    func testManyThreadsAtOnceEachGetTheirOwnDateBack() {
        let wrong = Counter()
        DispatchQueue.concurrentPerform(iterations: 8) { thread in
            for step in 0..<250 {
                let date = Date(timeIntervalSince1970: Double(1_700_000_000 + thread * 100_000 + step * 61))
                if StoredInstant.date(StoredInstant.text(date)) != date { wrong.add() }
            }
        }
        XCTAssertEqual(wrong.value, 0)
    }

    private final class Counter: @unchecked Sendable {
        private let lock = NSLock()
        private var count = 0
        func add() { lock.lock(); defer { lock.unlock() }; count += 1 }
        var value: Int { lock.lock(); defer { lock.unlock() }; return count }
    }
}
