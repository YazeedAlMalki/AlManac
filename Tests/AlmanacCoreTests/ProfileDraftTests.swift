import Testing
@testable import AlmanacCore

/// What Profile holds before Save. It asks before dropping any of it, so it has
/// to know what was changed (owner, 2026-12-31).
@Suite("Unsaved changes in Profile")
struct ProfileDraftTests {
    private func saved(height: Double? = nil, birthday: String? = nil) throws -> ProfileDraft {
        let store = ProfileStore(db: try TestDatabase())
        try store.updateHeight(height)
        try store.updateDateOfBirth(birthday)
        try store.updateSports(["running"])
        return ProfileDraft(try store.profile(), allergens: [.peanuts])
    }

    @Test("A form just opened has nothing to save, whatever is stored")
    func opened() throws {
        // "1990" was typed before there were lists; only the year can be shown.
        for (height, birthday) in [(nil, nil), (174.5, "1990")] as [(Double?, String?)] {
            let (one, again) = (try saved(height: height, birthday: birthday), try saved(height: height, birthday: birthday))
            #expect(one == again)
        }
        let draft = try saved(height: 174.5, birthday: "1990-03-05")
        #expect(draft.height == "174.5")
        #expect(draft.birthday.day == 5)
        #expect(draft.sports == ["Running"])
        #expect(draft.allergens == [.peanuts])
    }

    @Test("Each thing that can be changed counts as a change")
    func everyFieldCounts() throws {
        let opened = try saved()
        let changes: [(String, (inout ProfileDraft) -> Void)] = [
            ("display name", { $0.displayName += "x" }), ("first name", { $0.firstName = "x" }),
            ("last name", { $0.lastName = "x" }), ("email", { $0.email += "x" }),
            ("birthday", { $0.birthday.year = 1990 }), ("height", { $0.height = "170" }),
            ("sports", { $0.sports.append("Padel") }), ("sex", { $0.biologicalSex = .female }),
            ("units", { $0.unitBasis = $0.unitBasis == .kilograms ? .pounds : .kilograms }),
            ("experience", { $0.trainingExperience = .beginner }), ("blood type", { $0.bloodType = .unknown }),
            ("allergies", { $0.allergens = [] }),
        ]
        for (name, change) in changes {
            var draft = opened
            change(&draft)
            #expect(draft != opened, "\(name)")
            // And it is still there after a look at another screen.
            #expect(draft.keepingEdits(since: opened, over: opened) == draft, "\(name)")
        }
    }

    @Test("Coming back to the form keeps what was typed and takes in what another screen saved")
    func comingBack() throws {
        let opened = try saved()
        var draft = opened
        draft.birthday.year = 1990
        // The body figure asks for the height and saves it by itself.
        let back = draft.keepingEdits(since: opened, over: try saved(height: 170))
        #expect(back.birthday.year == 1990)
        #expect(back.height == "170")
    }

    @Test("A value changed in both places stays as it was typed here")
    func bothChanged() throws {
        let opened = try saved()
        var draft = opened
        draft.height = "180"
        let back = draft.keepingEdits(since: opened, over: try saved(height: 170))
        #expect(back.height == "180")
    }
}
