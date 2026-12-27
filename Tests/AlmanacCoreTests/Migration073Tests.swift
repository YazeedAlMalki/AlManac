import Foundation
import Testing
@testable import AlmanacCore

/// Migration 073: the diet layer on the goal snapshot.
@Suite("Migration 073, the diet profile")
struct Migration073Tests {
    @Test("A goal set before 073 keeps every number and reads as no diet, net carbs")
    func anOlderGoal() throws {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all.filter { $0.version < 73 }).migrate(db)
        try db.run("""
        INSERT INTO goal_target_snapshot (effective_date, goal, formula_version, calorie_target, protein_target_g,
                                          target_body_weight_kg, created_at)
        VALUES ('2026-09-01', 'cut', '1.0', 1900, 130, 72, '2026-09-01T09:00:00Z');
        """)
        #expect(try MigrationRunner(migrations: AlmanacMigrations.all.filter { $0.version <= 73 }).migrate(db) == [73])
        let row = try #require(try GoalTargetSnapshotStore(db: db).active(on: "2026-09-10"))
        #expect(row.goal == .cut && row.calorieTarget == 1_900 && row.proteinTargetG == 130)
        #expect(row.bodyCompositionTargets[.weight] == 72)
        #expect(row.diet == nil && row.carbCountingMode == .net && row.overrideDecisions.isEmpty && row.startChoice == nil)
    }

    @Test("The new columns refuse values they do not know")
    func checks() throws {
        let db = try TestDatabase()
        for (column, value) in [("carb_counting_mode", "some"), ("start_choice", "later"), ("ref_weight_basis", "ideal")] {
            #expect(throws: (any Error).self) {
                try db.run("""
                INSERT INTO goal_target_snapshot (effective_date, goal, formula_version, \(column), created_at)
                VALUES ('2026-09-01', 'cut', '1.0', ?, '2026-09-01T09:00:00Z');
                """, [.text(value)])
            }
        }
        #expect(throws: (any Error).self) {
            try PlannedTrainingStore(db: db).save(PlannedTraining(minutes: 60, effort: 11), on: LogicalDay("2026-09-01"))
        }
    }

    @Test("A day has one plan, and it can be changed and removed")
    func plans() throws {
        let store = PlannedTrainingStore(db: try TestDatabase()), day = LogicalDay("2026-09-01")
        try store.save(PlannedTraining(minutes: 60, effort: 7), on: day)
        try store.save(PlannedTraining(minutes: 90), on: day)
        #expect(try store.plan(on: day) == PlannedTraining(minutes: 90))
        #expect(try store.plan(on: LogicalDay("2026-09-02")) == nil)
        try store.save(nil, on: day)
        #expect(try store.plan(on: day) == nil)
    }
}
