import Testing
import Foundation

/// What App Store Connect reads out of the bundle, checked at the source: the
/// app target is not part of this package, so these read its files as text.
@Suite("TestFlight configuration")
struct TestFlightConfigurationTests {

    private static let native = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // AlmanacCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
        .appendingPathComponent("Native")

    /// Required-reason API category → the reasons a privacy manifest gives.
    private func declaredReasons(in manifest: String) throws -> [String: [String]] {
        let data = try Data(contentsOf: Self.native.appendingPathComponent(manifest))
        let plist = try #require(try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
        let entries = try #require(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        var reasons: [String: [String]] = [:]
        for entry in entries {
            let category = try #require(entry["NSPrivacyAccessedAPIType"] as? String)
            #expect(reasons[category] == nil, "\(category) is declared twice")
            reasons[category] = try #require(entry["NSPrivacyAccessedAPITypeReasons"] as? [String])
        }
        return reasons
    }

    /// The vendored SQLite calls the `stat` and `statfs` families, and Apple
    /// exempts only its own copy of SQLite.
    @Test("The app's privacy manifest covers UserDefaults, file timestamps and disk space")
    func appPrivacyManifest() throws {
        #expect(try declaredReasons(in: "Almanac/PrivacyInfo.xcprivacy") == [
            "NSPrivacyAccessedAPICategoryUserDefaults": ["CA92.1"],
            "NSPrivacyAccessedAPICategoryFileTimestamp": ["C617.1"],
            "NSPrivacyAccessedAPICategoryDiskSpace": ["E174.1"],
        ])
    }
}
