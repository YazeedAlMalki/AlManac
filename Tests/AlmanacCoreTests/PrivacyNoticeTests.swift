import Foundation
import Testing
@testable import AlmanacCore

@Suite("Privacy notice")
struct PrivacyNoticeTests {
    @Test("A new person sees no note; a later version shows one until it is opened")
    func note() throws {
        let name = "PrivacyNoticeTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        #expect(!PrivacyNotice.hasChanged(in: defaults, version: 1))
        PrivacyNotice.recordFirstLaunch(in: defaults, version: 1)
        #expect(!PrivacyNotice.hasChanged(in: defaults, version: 1))

        PrivacyNotice.recordFirstLaunch(in: defaults, version: 2)
        #expect(PrivacyNotice.hasChanged(in: defaults, version: 2), "launching the new version is not reading it")
        PrivacyNotice.markSeen(in: defaults, version: 2)
        #expect(!PrivacyNotice.hasChanged(in: defaults, version: 2))
    }
}
