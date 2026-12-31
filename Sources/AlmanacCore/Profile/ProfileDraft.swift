import Foundation

/// What Profile's form holds before Save.
///
/// One value rather than twelve, so the screen can tell whether anything was
/// changed and ask before dropping it (owner, 2026-12-31): a birthday and a
/// height entered and left without Save used to vanish without a word.
public struct ProfileDraft: Sendable, Equatable {
    public var displayName = ""
    public var firstName = ""
    public var lastName = ""
    public var email = ""
    public var birthday = DateParts()
    public var height = ""
    public var sports: [String] = []
    /// The parsed value, not the raw string. A stored value that does not parse
    /// becomes `.notSet` once, here, on the way in.
    public var biologicalSex = BiologicalSex.notSet
    public var unitBasis = UnitBasis.kilograms
    public var trainingExperience = TrainingExperience.notSet
    /// `nil` means "not recorded", which is different from `.unknown`: "I don't
    /// know" is an answer the person gave.
    public var bloodType: BloodType?
    public var allergens: Set<FoodAllergen> = []

    public init() {}

    public init(_ profile: UserProfile, allergens: Set<FoodAllergen>) {
        displayName = profile.displayName
        firstName = profile.firstName ?? ""
        lastName = profile.lastName ?? ""
        email = profile.email ?? ""
        birthday = profile.dateOfBirth.flatMap(DateParts.init(text:)) ?? DateParts()
        height = profile.heightCm.map(NumberEntry.text) ?? ""
        sports = SportList.tidied(profile.sports)
        biologicalSex = BiologicalSex.parse(profile.biologicalSex)
        unitBasis = profile.unitBasis
        trainingExperience = profile.trainingExperience
        bloodType = profile.bloodType
        self.allergens = allergens
    }

    /// `saved` with what was changed here since the form opened as `opened`, for
    /// when the form comes back from another screen that may have saved
    /// something itself.
    public func keepingEdits(since opened: ProfileDraft, over saved: ProfileDraft) -> ProfileDraft {
        var result = saved
        func keep<Value: Equatable>(_ field: WritableKeyPath<ProfileDraft, Value>) {
            if self[keyPath: field] != opened[keyPath: field] { result[keyPath: field] = self[keyPath: field] }
        }
        keep(\.displayName)
        keep(\.firstName)
        keep(\.lastName)
        keep(\.email)
        keep(\.birthday)
        keep(\.height)
        keep(\.sports)
        keep(\.biologicalSex)
        keep(\.unitBasis)
        keep(\.trainingExperience)
        keep(\.bloodType)
        keep(\.allergens)
        return result
    }
}
