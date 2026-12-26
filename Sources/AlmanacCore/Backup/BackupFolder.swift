import Foundation

public extension BackupService {
    /// Makes sure the folder that holds the on-device backups exists and is left
    /// out of iCloud and computer backups of the phone.
    ///
    /// The backups in it are not encrypted, and `docs/PRIVACY.md` promises that
    /// they stay on the phone. The mark is on the folder and covers what is
    /// inside. Call this every time the folder is used: one made by an earlier
    /// version has no mark. (Audit finding S-23.)
    static func prepareFolder(at url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        #if canImport(Darwin)
        var folder = url
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        #endif
    }
}
