import Foundation

/// One shipped exercise picture's own licence record, from
/// `exercise-pictures.json` (written by `tools/exercises`). Separate from the
/// exercise's `licenseGroup`, which covers its data: a record's name and muscles
/// can come from one source and its picture from another.
public struct ExercisePicture: Sendable, Hashable, Decodable {
    /// As `exerciseCatalog.graphicPath` stores it.
    public let path: String
    public let source: String
    public let author: String
    public let license: String
    public let licenseUrl: String
    public let sourceUrl: String
    /// What was changed from the original, which CC BY and CC BY-SA ask us to say.
    public let changes: String
}

public enum ExercisePictures {
    public static let all: [ExercisePicture] = {
        guard let url = Bundle.module.url(forResource: "exercise-pictures", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let pictures = try? JSONDecoder().decode([ExercisePicture].self, from: data) else {
            assertionFailure("exercise-pictures.json missing from AlmanacCore's resource bundle, or unreadable")
            return []
        }
        return pictures
    }()
}

public struct UnlicensedExercisePicture: Error, CustomStringConvertible, Sendable {
    public let path: String
    public let license: String?
    public var description: String {
        guard let license else { return "BUILD FAILURE: exercise picture '\(path)' has no licence record." }
        return "BUILD FAILURE: exercise picture '\(path)' has licence '\(license)', which is not allowed."
    }
}

/// The owner's rule (2026-12-31) as a build failure: a picture ships only under
/// CC0 / public domain, CC BY, CC BY-SA or CC BY-ND. Run by the test suite, not at
/// launch: a wrong licence is ours to fix, not a reason to lock someone out.
public enum ExercisePictureAudit {
    static let allowedLicences: Set<String> = ["CC0", "Public domain", "CC BY", "CC BY-SA", "CC BY-ND"]

    /// The version is dropped before comparing whole names, so "CC BY-NC 4.0"
    /// cannot pass as "CC BY".
    static func isAllowed(_ license: String) -> Bool {
        if allowedLicences.contains(license) { return true }
        guard let space = license.lastIndex(of: " "),
              Double(license[license.index(after: space)...]) != nil else { return false }
        return allowedLicences.contains(String(license[..<space]))
    }

    public static func assertShippable(files: [String], pictures: [ExercisePicture] = ExercisePictures.all) throws {
        let byPath = Dictionary(grouping: pictures, by: \.path)
        for picture in pictures where !isAllowed(picture.license) {
            throw UnlicensedExercisePicture(path: picture.path, license: picture.license)
        }
        for file in files where byPath[file] == nil {
            throw UnlicensedExercisePicture(path: file, license: nil)
        }
    }
}
