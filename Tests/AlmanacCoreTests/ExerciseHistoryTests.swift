import Testing
@testable import AlmanacCore

@Suite("ExerciseHistory Tests")
struct ExerciseHistoryTests {
    private struct ReadError: Error {}

    private func point(bout: Int64, session: Int64) -> ExerciseProgressPoint {
        ExerciseProgressPoint(sessionId: session, date: "2026-12-26", boutId: bout,
                              prescriptionType: "reps_load", actualSets: 3, actualReps: 5,
                              actualLoadKg: 60, actualDurationSeconds: nil,
                              actualDistanceMeters: nil, actualRounds: nil, prescribedReps: nil)
    }

    @Test("Two bouts in one session are one session")
    func countsSessionsNotBouts() {
        var history = ExerciseHistory()
        history.read { [point(bout: 1, session: 7), point(bout: 2, session: 7)] }
        #expect(history.sessionCount == 1)
    }

    @Test("A first read that fails is a failure, not an empty history")
    func failedFirstRead() {
        var history = ExerciseHistory()
        history.read { throw ReadError() }
        #expect(history.readFailed)
        #expect(history.points == nil)
    }

    @Test("A re-read that fails keeps the history already read")
    func failedReread() {
        var history = ExerciseHistory()
        history.read { [point(bout: 1, session: 7)] }
        history.read { throw ReadError() }
        #expect(history.readFailed)
        #expect(history.points == [point(bout: 1, session: 7)])
    }

    @Test("A read that succeeds clears the failure")
    func recovery() {
        var history = ExerciseHistory()
        history.read { throw ReadError() }
        history.read { [] }
        #expect(!history.readFailed)
        #expect(history.points == [])
    }
}
