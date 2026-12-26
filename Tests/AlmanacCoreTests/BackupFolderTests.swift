import Foundation
import Testing
@testable import AlmanacCore

/// `docs/PRIVACY.md` promises that the on-device Backups folder is left out of iCloud
/// and computer backups. Those files are not encrypted (audit finding S-23).
@Suite("The on-device Backups folder")
struct BackupFolderTests {

    private func withTempDir(_ body: (URL) throws -> Void) throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("almanac-backup-folder-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try body(dir)
    }

    @Test("It is created when missing, and preparing it again keeps what is inside")
    func createsAndKeeps() throws {
        try withTempDir { dir in
            let folder = dir.appendingPathComponent("Backups", isDirectory: true)
            try BackupService.prepareFolder(at: folder)
            let file = folder.appendingPathComponent("one.almanac-backup")
            try Data("kept".utf8).write(to: file)
            try BackupService.prepareFolder(at: folder)
            #expect(try Data(contentsOf: file) == Data("kept".utf8))
        }
    }

    // Device backups are Apple's; Linux has nothing to exclude the folder from.
    #if canImport(Darwin)
    @Test("It is left out of device backups, also when an earlier version made it", arguments: [false, true])
    func isLeftOutOfDeviceBackups(existedBefore: Bool) throws {
        try withTempDir { dir in
            let folder = dir.appendingPathComponent("Backups", isDirectory: true)
            if existedBefore { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
            try BackupService.prepareFolder(at: folder)
            let read = URL(fileURLWithPath: folder.path, isDirectory: true)
            #expect(try read.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
        }
    }
    #endif
}
