import Foundation
import Testing
@testable import AlmanacCore

/// The owner's rules for exercise pictures (2026-12-31): only licences that
/// allow earning money, and compressed to save space.
@Suite("Exercise pictures: licence and size")
struct ExercisePictureTests {
    private func shippedFiles() throws -> [String: Int] {
        var files: [String: Int] = [:]
        for folder in ExerciseGraphics.folders {
            let url = try #require(Bundle.module.url(forResource: folder, withExtension: nil), "\(folder)")
            for file in try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey])
            where file.pathExtension != "json" {
                let path = folder == ExerciseGraphics.directory ? file.lastPathComponent : "\(folder)/\(file.lastPathComponent)"
                files[path] = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize
            }
        }
        return files
    }

    @Test("Every shipped picture has its own licence record, and the licence is allowed")
    func everyPictureIsLicensed() throws {
        let files = try shippedFiles()
        #expect(files.count == 440)
        try ExercisePictureAudit.assertShippable(files: files.keys.sorted())
    }

    @Test("Every record names its author, licence link, source and what was changed")
    func recordsAreComplete() throws {
        for picture in ExercisePictures.all {
            for value in [picture.author, picture.licenseUrl, picture.sourceUrl, picture.changes] {
                #expect(!value.isEmpty, "\(picture.path)")
            }
        }
    }

    @Test("A picture with any other licence, or none, fails the build", arguments: [
        "Unlicense", "CC BY-NC 4.0", "CC BY-NC-SA 4.0", "CC BY-NC-ND 4.0", "MIT", "",
    ])
    func otherLicencesAreRefused(licence: String) {
        #expect(throws: UnlicensedExercisePicture.self) {
            try ExercisePictureAudit.assertShippable(files: ["x.png"], pictures: [picture(licence)])
        }
        #expect(throws: UnlicensedExercisePicture.self) {
            try ExercisePictureAudit.assertShippable(files: ["y.png"], pictures: [picture("CC0 1.0")])
        }
    }

    @Test("The licences the owner allows pass", arguments: [
        "CC0 1.0", "Public domain", "CC BY 4.0", "CC BY-SA 3.0", "CC BY-SA 4.0", "CC BY-ND 4.0",
    ])
    func allowedLicencesPass(licence: String) {
        #expect(throws: Never.self) {
            try ExercisePictureAudit.assertShippable(files: ["x.png"], pictures: [picture(licence)])
        }
    }

    @Test("No picture is over 30 KB, and all of them are under 6 MB")
    func picturesAreCompressed() throws {
        let files = try shippedFiles()
        for (path, size) in files { #expect(size <= 30_000, "\(path): \(size) bytes") }
        #expect(files.values.reduce(0, +) < 6_000_000)
    }

    private func picture(_ licence: String) -> ExercisePicture {
        ExercisePicture(path: "x.png", source: "s", author: "a", license: licence,
                        licenseUrl: "l", sourceUrl: "u", changes: "c")
    }
}
