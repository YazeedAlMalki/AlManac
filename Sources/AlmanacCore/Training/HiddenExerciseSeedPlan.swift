import Foundation

/// A launch argument that plants an exercise no longer in the library, for UI
/// tests: one bout logged today, one template and one program day hold it, as on
/// a phone Migration 076 upgraded. No screen can hide an exercise, and a new
/// simulator never had one.
///
/// `-AlmanacSeedHiddenExercise plant` replaces what an earlier run left;
/// `clear` only removes it. Everything it touches is found by its own names, so
/// nothing else in the simulator's shared database changes.
///
/// An ordinary launch carries no such argument and gets nil; that and the
/// `#if DEBUG` around the one call site keep this away from real records.
public enum HiddenExerciseSeedPlan: String, Sendable {
    case plant, clear

    public static let launchArgument = "-AlmanacSeedHiddenExercise"
    static let sourceId = "ui-test"
    static let exercise = "Hidden test exercise", template = "Hidden test template"
    static let program = "Hidden test program", day = "Hidden test day"

    public static func fromLaunchArguments(_ arguments: [String]) -> HiddenExerciseSeedPlan? {
        guard let index = arguments.firstIndex(of: launchArgument), arguments.indices.contains(index + 1) else { return nil }
        return HiddenExerciseSeedPlan(rawValue: arguments[index + 1])
    }

    public func apply(into db: Database, now: Date, timeModel: TimeModel) throws {
    }
}
