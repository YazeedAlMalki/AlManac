import Foundation

public extension BackupService {
    /// The largest file read whole into memory to open or encrypt a backup:
    /// 1 GB, SQLite's own limit for one value, which is how a backup holds the
    /// database.
    static let maximumFileBytes: Int64 = 1_000_000_000

    /// Call before reading a file a person picked. A larger one would use up the
    /// phone's memory and close the app halfway; this says why instead.
    /// (Audit finding S-06.)
    static func refuseIfTooLarge(fileAt path: String) throws {
        let file = URL(fileURLWithPath: path).resolvingSymlinksInPath().path
        let size = try FileManager.default.attributesOfItem(atPath: file)[.size] as? NSNumber
        guard (size?.int64Value ?? 0) <= maximumFileBytes else { throw BackupError.fileTooLarge }
    }
}
