import Foundation

/// The numbers a log form holds for one bout, before it is saved.
///
/// The form keeps what was typed when the exercise changes, so switching back
/// shows it again. Fields of the earlier exercise can therefore still be filled
/// while hidden, and `shown(for:)` drops them at save.
public struct BoutActuals: Equatable, Sendable {
    public var sets: Int?
    public var reps: Int?
    public var loadKg: Double?
    public var durationSeconds: Double?
    public var distanceMeters: Double?
    public var rounds: Int?

    public init(sets: Int? = nil, reps: Int? = nil, loadKg: Double? = nil,
                durationSeconds: Double? = nil, distanceMeters: Double? = nil, rounds: Int? = nil) {
        self.sets = sets
        self.reps = reps
        self.loadKg = loadKg
        self.durationSeconds = durationSeconds
        self.distanceMeters = distanceMeters
        self.rounds = rounds
    }

    /// Only the numbers the form shows for this prescription type; the rest are
    /// nil. A type with no numeric fields, or an unknown one, keeps nothing.
    ///
    /// This table mirrors `LogBoutView.detailFields(for:)`: change both
    /// together. `PrescriptionKind.recordsLoad` and its siblings are not used
    /// because they disagree with the form (it shows no load for
    /// `time_under_load`, for example).
    public func shown(for prescriptionType: String) -> BoutActuals {
        switch PrescriptionKind(rawValue: prescriptionType) {
        case .repsLoad:
            return BoutActuals(sets: sets, reps: reps, loadKg: loadKg)
        case .repsBodyweight:
            return BoutActuals(sets: sets, reps: reps)
        case .distance:
            return BoutActuals(sets: sets, distanceMeters: distanceMeters)
        case .duration, .timeUnderLoad, .holdStretch:
            return BoutActuals(sets: sets, durationSeconds: durationSeconds)
        case .workInTime, .roundsForTime:
            return BoutActuals(rounds: rounds)
        case .interval, .qualityReps, .release, .sessionOnly, nil:
            return BoutActuals()
        }
    }
}
