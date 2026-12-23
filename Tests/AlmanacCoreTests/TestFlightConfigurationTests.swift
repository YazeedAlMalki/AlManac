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

    /// The widget links the same SQLite and reads no UserDefaults, so it
    /// declares two categories and not the app's third.
    @Test("The widget's privacy manifest covers file timestamps and disk space")
    func widgetPrivacyManifest() throws {
        #expect(try declaredReasons(in: "AlmanacWidgets/PrivacyInfo.xcprivacy") == [
            "NSPrivacyAccessedAPICategoryFileTimestamp": ["C617.1"],
            "NSPrivacyAccessedAPICategoryDiskSpace": ["E174.1"],
        ])
    }

    /// One object of the hand-written project file, from its definition to the
    /// `};` that closes it. Good for objects that nest no dictionary.
    private func projectObject(_ id: String) throws -> String {
        let project = try project()
        let start = try #require(project.range(of: "\(id) = {"), "no object \(id) in the project")
        let end = try #require(project.range(of: "};", range: start.upperBound..<project.endIndex))
        return String(project[start.lowerBound..<end.upperBound])
    }

    private func project() throws -> String {
        try String(contentsOf: Self.native.appendingPathComponent("Almanac.xcodeproj/project.pbxproj"), encoding: .utf8)
    }

    /// A manifest in the folder but in no resources phase never reaches the
    /// `.appex`, and nothing in the build says so.
    @Test("The widget target copies its own privacy manifest")
    func widgetManifestIsBundled() throws {
        #expect(try projectObject("FD0000000000000000000003").contains("TP0000000000000000000006"))
        #expect(try projectObject("TP0000000000000000000006").contains("fileRef = TP0000000000000000000005;"))
        #expect(try projectObject("TP0000000000000000000005").contains("path = PrivacyInfo.xcprivacy;"))
        // The group whose path is AlmanacWidgets, so not the app's file again.
        let group = try projectObject("FC0000000000000000000001")
        #expect(group.contains("path = AlmanacWidgets;") && group.contains("TP0000000000000000000005"))
    }

    /// What the permission sheet has to call each HealthKit type.
    private static let healthTypeNames = [
        "dietaryWater": "water",
        "stepCount": "steps",
        "restingHeartRate": "resting heart rate",
        "heartRateVariabilitySDNN": "heart rate variability",
        "activeEnergyBurned": "active and resting energy",
        "basalEnergyBurned": "active and resting energy",
        "bodyMass": "weight",
        "bodyFatPercentage": "body fat",
        "leanBodyMass": "lean body mass",
        "waistCircumference": "waist circumference",
        "sleepAnalysis": "sleep",
        "workoutType": "workouts",
    ]

    /// `HealthKitProvider` reads every type it maps, so a type added there
    /// fails here until the text in both configurations names it.
    @Test("The Health read text names every type HealthKitProvider reads")
    func healthReadTextNamesEveryType() throws {
        let provider = try String(contentsOf: Self.native.appendingPathComponent("Almanac/HealthKitProvider.swift"), encoding: .utf8)
        let types = Set(try captures(#"HK(?:Quantity|Category)Type\(\.(\w+)\)"#, in: provider)
            + captures(#"HKObjectType\.(workoutType)\(\)"#, in: provider))
        #expect(types == Set(Self.healthTypeNames.keys), "the types read and the names listed here differ")

        let texts = try captures(#"INFOPLIST_KEY_NSHealthShareUsageDescription = "([^"]*)";"#, in: project())
        #expect(texts.count == 2, "expected one read text each for Debug and Release")
        #expect(Set(texts).count == 1, "Debug and Release ask with different texts")
        for text in texts {
            let missing = Set(Self.healthTypeNames.values).filter { !text.contains($0) }.sorted()
            #expect(missing.isEmpty, "the read text does not name: \(missing)")
        }
    }

    /// The owner's export-compliance answer (2026-11-23). Without the key, App
    /// Store Connect holds every upload until the question is answered.
    @Test("Both app configurations answer the export-compliance question")
    func exportCompliance() throws {
        for id in ["7082CC0B6FC1282FCEABD07A", "639A7CA24D39909E713B47F7"] {
            let configuration = try projectObject(id)
            #expect(configuration.contains("PRODUCT_BUNDLE_IDENTIFIER = com.almanac.personal;"), "\(id) is not the app target's")
            #expect(configuration.contains("INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO;"), "\(id) leaves the question open")
        }
    }

    /// The first capture group of every match.
    private func captures(_ pattern: String, in text: String) throws -> [String] {
        try NSRegularExpression(pattern: pattern)
            .matches(in: text, range: NSRange(text.startIndex..., in: text))
            .compactMap { Range($0.range(at: 1), in: text).map { String(text[$0]) } }
    }
}
