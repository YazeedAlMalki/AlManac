import Foundation
import CSQLite

public struct SQLiteError: Error, CustomStringConvertible, CustomDebugStringConvertible, Sendable {
    public let code: Int32
    public let message: String
    public let sql: String?

    public init(code: Int32, message: String, sql: String? = nil) {
        self.code = code
        self.message = message
        self.sql = sql
    }

    static func from(_ handle: OpaquePointer?, code: Int32, sql: String? = nil) -> SQLiteError {
        let msg = handle.flatMap { String(cString: sqlite3_errmsg($0)) } ?? "unknown sqlite error"
        return SQLiteError(code: code, message: msg, sql: sql)
    }

    /// What an error message on screen shows, so it leaves the statement out:
    /// that is of no use to the person reading it. (Audit finding S-17.)
    public var description: String { "SQLite error \(code): \(message)" }

    /// The same with the statement, for `String(reflecting:)` and the debugger.
    public var debugDescription: String {
        sql.map { "\(description) — while running: \($0)" } ?? description
    }
}

@inline(__always)
func check(_ code: Int32, _ handle: OpaquePointer?, sql: String? = nil) throws {
    guard code == SQLITE_OK || code == SQLITE_DONE || code == SQLITE_ROW else {
        throw SQLiteError.from(handle, code: code, sql: sql)
    }
}
