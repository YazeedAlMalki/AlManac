import Foundation
#if canImport(ImageIO)
import ImageIO
#endif

/// Locates an exercise's demonstration graphic inside AlmanacCore's resource
/// bundle. The files are copied, not processed, so the path is stable. A bare
/// file name is workout-guide's (its rows were stored before there was a
/// second source); any other source's path names its folder
/// (`everkinetic/0284-tension.png`). All are white lines on a clear background.
public enum ExerciseGraphics {
    public static let directory = "workout-guide"
    /// Every folder pictures ship in.
    public static let folders = [directory, "everkinetic", "open-exercise-art"]

    public static func url(named name: String) -> URL? {
        // The path comes from the database, which a restored backup can supply.
        // It names a file inside a folder, never a way out. (Audit finding S-19.)
        guard !name.split(separator: "/").contains("..") else { return nil }
        let parts = name.split(separator: "/", maxSplits: 1).map(String.init)
        let (folder, file) = parts.count == 2 ? (parts[0], parts[1]) : (directory, name)
        return Bundle.module.url(forResource: file, withExtension: nil, subdirectory: folder)
    }

    #if canImport(ImageIO)
    /// The picture at most `maxPixels` on its longer side, already decoded, or
    /// nil when there is none. ImageIO makes the small copy without the app ever
    /// holding the full one; a picture smaller than that keeps its size.
    public static func image(named name: String, maxPixels: Int) -> CGImage? {
        guard let url = url(named: name),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixels,
        ] as CFDictionary)
    }
    #endif
}

public struct MissingExerciseGraphic: Error, CustomStringConvertible, Sendable {
    public let exerciseId: String
    public let graphicPath: String?
    public init(exerciseId: String, graphicPath: String?) {
        self.exerciseId = exerciseId
        self.graphicPath = graphicPath
    }
    public var description: String {
        if let graphicPath {
            return "BUILD FAILURE: exercise '\(exerciseId)' names graphic '\(graphicPath)', which is not in the bundle."
        }
        return "BUILD FAILURE: exercise '\(exerciseId)' would ship without a demonstration graphic."
    }
}

/// The "graphic per exercise" rule as a build failure rather than a content
/// gap discovered after release: every row given to it must name a graphic
/// that is actually bundled. Mirrors `AttributionAudit` / `BundleGuard`.
public enum ExerciseGraphicAudit {
    public static func assertEveryExerciseHasGraphic<S: Sequence>(_ entries: S) throws
    where S.Element == ExerciseCatalogEntry {
        for entry in entries {
            guard let path = entry.graphicPath, ExerciseGraphics.url(named: path) != nil else {
                throw MissingExerciseGraphic(exerciseId: entry.exerciseId, graphicPath: entry.graphicPath)
            }
        }
    }
}
