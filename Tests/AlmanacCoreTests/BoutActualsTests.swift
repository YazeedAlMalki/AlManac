import Testing
@testable import AlmanacCore

/// The log form keeps what was typed when the exercise changes, so all six
/// numbers can be filled at once. Only the shown ones may be saved.
@Suite("Bout actuals: only the shown fields")
struct BoutActualsTests {
    private let filled = BoutActuals(sets: 3, reps: 6, loadKg: 40,
                                     durationSeconds: 90, distanceMeters: 400, rounds: 5)

    /// Written out by hand rather than derived, and with no `default`, so a
    /// new kind has to be given a row here.
    private func expected(for kind: PrescriptionKind) -> BoutActuals {
        switch kind {
        case .repsLoad: return BoutActuals(sets: 3, reps: 6, loadKg: 40)
        case .repsBodyweight: return BoutActuals(sets: 3, reps: 6)
        case .distance: return BoutActuals(sets: 3, distanceMeters: 400)
        case .duration, .timeUnderLoad, .holdStretch: return BoutActuals(sets: 3, durationSeconds: 90)
        case .workInTime, .roundsForTime: return BoutActuals(rounds: 5)
        case .interval, .qualityReps, .release, .sessionOnly: return BoutActuals()
        }
    }

    @Test("Each prescription type keeps exactly the fields its form shows",
          arguments: PrescriptionKind.allCases)
    func keepsOnlyShownFields(kind: PrescriptionKind) {
        #expect(filled.shown(for: kind.rawValue) == expected(for: kind))
    }

    @Test("An unknown type keeps nothing", arguments: ["", "not_a_type", "REPS_LOAD"])
    func unknownTypeKeepsNothing(type: String) {
        #expect(filled.shown(for: type) == BoutActuals())
    }

    @Test("A shown field left empty stays empty")
    func emptyStaysEmpty() {
        for kind in PrescriptionKind.allCases {
            #expect(BoutActuals().shown(for: kind.rawValue) == BoutActuals())
        }
    }
}
