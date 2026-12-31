import SwiftUI
import AlmanacCore
import Foundation

/// Past training sessions, and what was done in them.
///
/// Closes one of the three gaps `docs/features/training.md` §2 lists: the
/// Training screen showed *today* only, so there was nowhere to look at what
/// happened last Tuesday. Bouts are editable here, which closes the other gap —
/// until now today's screen could only delete one.
///
/// **Ruled rows, no prominent card.** A review of many days has no single object
/// to be prominent about, and a filled panel per session would make a long list
/// read as a stack of unrelated boxes. The period is the header.
///
/// **A HealthKit-derived session is read-only, and says so.** Its rows came from
/// a watch, not from the user, so editing them would write a number the source
/// will overwrite on the next sync. `WorkoutSessionEntry.isOwnLog` is the test
/// for that, and the row is labelled rather than silently inert.
@MainActor
struct TrainingSessionReviewView: View {
    let db: Database?
    @ObservedObject var model: TrainingModel

    @State private var days: [String] = []
    @State private var sessionsByDay: [String: [WorkoutSessionEntry]] = [:]
    @State private var boutsBySession: [Int64: [WorkoutBoutEntry]] = [:]
    @State private var templates: [Int64: String] = [:]
    @State private var calories: [Int64: WorkoutCalories] = [:]
    @State private var period: Period = .thirtyDays
    @State private var editing: WorkoutBoutEntry?
    @State private var error: String?
    @State private var readProblem: String?

    private enum Period: Int, CaseIterable, Identifiable {
        case sevenDays, thirtyDays, ninetyDays
        var id: Int { rawValue }
        var dayCount: Int {
            switch self {
            case .sevenDays: return 7
            case .thirtyDays: return 30
            case .ninetyDays: return 90
            }
        }
        var title: String {
            switch self {
            case .sevenDays: return String(localized: "Last 7 days")
            case .thirtyDays: return String(localized: "Last 30 days")
            case .ninetyDays: return String(localized: "Last 90 days")
            }
        }
    }

    private let timeModel = TimeModel(timeZone: .current)

    var body: some View {
        List {
            if let readProblem {
                Section { AlmanacProblemNote(text: readProblem) }
            }

            if days.isEmpty {
                Section {
                    Text("No sessions in this period.")
                        .font(AlmanacTypography.font(.body))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }

            ForEach(days, id: \.self) { day in
                Section {
                    ForEach(sessionsByDay[day] ?? []) { session in
                        sessionSection(session)
                    }
                } header: {
                    AlmanacSectionHeader(title: day, detail: sessionCountLabel(for: day))
                }
            }

            Section {
                Picker("Period", selection: $period) {
                    ForEach(Period.allCases) { option in
                        Text(option.title).tag(option)
                    }
                }
                .accessibilityIdentifier("training-review-period")
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Sessions auto-logged from Apple Health are shown but not editable — the watch is the source for those figures.")
                    Text("Calories are estimates of what a workout used above rest. They are never added to your calorie target. An effort of 5 or 6 counts as moderate, 7 or more as vigorous. There is no published figure for lighter effort, so none is shown.")
                }
            }
        }
        .listStyle(.insetGrouped)
        .almanacModuleSurface()
        .navigationTitle("Training history")
        .task { reload() }
        .onChange(of: period) { _, _ in reload() }
        .sheet(item: $editing) { bout in
            BoutActualsEditor(db: db, model: model, bout: bout) { reload() }
        }
        .editorError($error)
    }

    // MARK: - Rows

    @ViewBuilder
    private func sessionSection(_ session: WorkoutSessionEntry) -> some View {
        let bouts = boutsBySession[session.id] ?? []
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(sessionTitle(session))
                    .font(AlmanacTypography.font(.bodyMedium))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                Spacer(minLength: 10)
                if let minutes = session.durationMinutes {
                    Text("\(minutes) min")
                        .font(AlmanacTypography.font(.data).monospacedDigit())
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }

            if let estimate = calories[session.id] {
                Text(caloriesText(estimate))
                    .font(AlmanacTypography.font(.caption).monospacedDigit())
                    .foregroundStyle(AlmanacPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("session-calories-\(session.id)")
            }
            if session.durationMinutes != nil {
                Picker("Effort", selection: Binding(get: { session.rpe }, set: { setEffort($0, of: session) })) {
                    Text("Not specified").tag(Int?.none)
                    ForEach(1...10, id: \.self) { Text($0, format: .number).tag(Int?.some($0)) }
                }
                .font(AlmanacTypography.font(.caption))
                .accessibilityIdentifier("session-effort-\(session.id)")
            }

            if let template = session.prescribedWorkoutId.flatMap({ templates[$0] }) {
                Text("From template: \(template)")
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textSecondary)
            }
            if !session.isOwnLog {
                Text("From Apple Health — read only.")
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textSecondary)
            }
            if let notes = session.notes, !notes.isEmpty {
                Text(notes)
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if bouts.isEmpty {
                Text("No bouts recorded.")
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textSecondary)
            } else {
                ForEach(bouts) { bout in
                    boutRow(bout, editable: session.isOwnLog)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func boutRow(_ bout: WorkoutBoutEntry, editable: Bool) -> some View {
        let name = model.exerciseName(for: bout.exerciseCatalogId)
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(name)
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                Spacer(minLength: 10)
                Text(actualLabel(bout))
                    .font(AlmanacTypography.font(.data).monospacedDigit())
                    .foregroundStyle(AlmanacPalette.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            HStack(spacing: 6) {
                Text(prescriptionTypeName(bout.prescriptionType))
                if let prescribed = prescribedLabel(bout) {
                    Text("·")
                    Text("prescribed \(prescribed)")
                }
                if let rpe = bout.rpe {
                    Text("·")
                    Text("RPE \(rpe)/10")
                }
            }
            .font(AlmanacTypography.font(.caption))
            .foregroundStyle(AlmanacPalette.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(minHeight: AlmanacMetrics.minimumControl)
        .contentShape(Rectangle())
        .onTapGesture { if editable { editing = bout } }
        .accessibilityIdentifier("bout-row-\(bout.id)")
        .accessibilityHint(editable ? String(localized: "Opens this bout to correct what was actually done") : String(localized: "Read only"))
    }

    private func caloriesText(_ estimate: WorkoutCalories) -> String {
        let amount = TargetRow.amount(estimate.kilocalories, of: .calories)
        switch estimate.source {
        case .appleHealth: return String(localized: "Estimate: \(amount) active, from Apple Health")
        case .heartRate: return String(localized: "Estimate: \(amount) active, from your heart rate")
        case .effort: return String(localized: "Estimate: \(amount) active, from your weight, time and effort")
        }
    }

    private func setEffort(_ effort: Int?, of session: WorkoutSessionEntry) {
        guard let db else { return }
        do {
            try WorkoutSessionStore(db: db).setEffort(id: session.id, to: effort)
            reload()
        } catch { self.error = error.localizedDescription }
    }

    // MARK: - Labelling

    private func sessionTitle(_ session: WorkoutSessionEntry) -> String {
        if let type = session.sessionType { return WorkoutActivity.displayName(forStored: type) }
        if session.prescribedWorkoutId != nil { return String(localized: "Templated session") }
        return String(localized: "Training")
    }

    private func sessionCountLabel(for day: String) -> String? {
        guard let count = sessionsByDay[day]?.count, count > 1 else { return nil }
        return String(localized: "\(count) sessions")
    }

    /// What was actually done, in the words its prescription type calls for.
    ///
    /// Only the groups the type records — a timed hold has no load in it, and
    /// printing "0 kg" beside one would be a number nobody lifted.
    private func actualLabel(_ bout: WorkoutBoutEntry) -> String {
        guard let kind = PrescriptionKind(rawValue: bout.prescriptionType) else {
            // An unrecognised type is a data problem, not an empty result. Says
            // so rather than printing nothing that reads as "did nothing".
            return String(localized: "Unrecognised type")
        }
        let values = BoutActuals(sets: bout.actualSets, reps: bout.actualReps, loadKg: bout.actualLoadKg,
                                 durationSeconds: bout.actualDurationSeconds,
                                 distanceMeters: bout.actualDistanceMeters, rounds: bout.actualRounds)
        return performanceLabel(kind, values) ?? String(localized: "Not recorded")
    }

    private func prescribedLabel(_ bout: WorkoutBoutEntry) -> String? {
        guard let kind = PrescriptionKind(rawValue: bout.prescriptionType) else { return nil }
        return performanceLabel(kind, BoutActuals(
            sets: bout.prescribedSets, reps: bout.prescribedReps, loadKg: bout.prescribedLoadKg,
            durationSeconds: bout.prescribedDurationSeconds,
            distanceMeters: bout.prescribedDistanceMeters, rounds: bout.prescribedRounds))
    }

    // MARK: - Load

    private func reload() {
        guard let db else { return }
        do {
            let end = timeModel.logicalDay(Date())
            let start = advance(end, by: -(period.dayCount - 1))
            let sessions = try WorkoutSessionStore(db: db).sessions(from: start.value, to: advance(end, by: 1).value)

            var byDay: [String: [WorkoutSessionEntry]] = [:]
            for session in sessions { byDay[session.date, default: []].append(session) }
            sessionsByDay = byDay
            days = byDay.keys.sorted(by: >)

            let boutStore = WorkoutBoutStore(db: db)
            var bouts: [Int64: [WorkoutBoutEntry]] = [:]
            for session in sessions {
                bouts[session.id] = try boutStore.bouts(sessionId: session.id)
            }
            boutsBySession = bouts
            let estimator = WorkoutCalorieEstimator(db: db, timeModel: timeModel)
            calories = try Dictionary(uniqueKeysWithValues: sessions.compactMap { session in
                try estimator.calories(for: session).map { (session.id, $0) }
            })

            // Read every template, including discontinued ones, because a past
            // session may name one — `templates()` lists only the live set.
            var names: [Int64: String] = [:]
            for session in sessions {
                guard let id = session.prescribedWorkoutId, names[id] == nil,
                      let template = try PrescribedWorkoutStore(db: db).workout(id: id) else { continue }
                names[id] = template.name
            }
            templates = names

            model.refresh()
            readProblem = nil
        } catch {
            self.error = String(describing: error)
            readProblem = String(localized: "Could not read your training history.")
            days = []
            sessionsByDay = [:]
            boutsBySession = [:]
            calories = [:]
        }
    }

    private func advance(_ day: LogicalDay, by amount: Int) -> LogicalDay {
        var cursor = day
        for _ in 0..<abs(amount) {
            let next = amount < 0 ? timeModel.day(before: cursor) : timeModel.day(after: cursor)
            guard let stepped = next else { return cursor }
            cursor = stepped
        }
        return cursor
    }
}

/// Corrects what was actually done in one bout.
///
/// The prescription fields are not on this form at all. They are what was
/// planned, and an editor that offered them would make "I had meant to do four
/// reps" indistinguishable from "I did four reps" — which is the distinction the
/// prescribed/actual split exists to keep.
///
/// Internal rather than private since 2026-10-06: the Training screen opens it
/// for today's bouts too, which is where a session started from a template is
/// filled in.
@MainActor
struct BoutActualsEditor: View {
    let db: Database?
    let model: TrainingModel
    let bout: WorkoutBoutEntry
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var sets = ""
    @State private var reps = ""
    @State private var loadKg = ""
    @State private var durationSeconds = ""
    @State private var distanceMeters = ""
    @State private var rounds = ""
    @State private var elapsedSeconds = ""
    @State private var avgHeartRate = ""
    @State private var rpe: Int?
    @State private var notes = ""
    @State private var error: String?
    /// Coming back from the exercise's page appears again, and must not put the
    /// stored values over what has been typed.
    @State private var hasLoaded = false

    private var kind: PrescriptionKind? { PrescriptionKind(rawValue: bout.prescriptionType) }

    var body: some View {
        NavigationStack {
            Form {
                // The only way to the page of an exercise no longer in the
                // library, which no list there shows.
                if let exercise = model.exercise(for: bout.exerciseCatalogId) {
                    Section {
                        NavigationLink {
                            ExerciseProgressView(model: model, exercise: exercise)
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name).foregroundStyle(AlmanacPalette.textPrimary)
                                Text("History")
                                    .font(AlmanacTypography.font(.caption))
                                    .foregroundStyle(AlmanacPalette.textSecondary)
                            }
                        }
                        .accessibilityIdentifier("bout-exercise-page")
                    }
                }
                if kind == nil {
                    Section {
                        Text("This bout's prescription type (\(bout.prescriptionType)) is not one of the twelve this app knows, so the fields that belong to it cannot be shown. The row can still be given a note or deleted.")
                            .font(AlmanacTypography.font(.body))
                            .foregroundStyle(AlmanacPalette.textSecondary)
                    }
                }

                if let kind {
                    Section {
                        if kind.recordsReps || bout.prescribedSets != nil {
                            NumberField(String(localized: "Sets"), text: $sets,
                                        entry: Self.sets.starting(at: bout.prescribedSets.map(Double.init)))
                        }
                        if kind.recordsReps {
                            NumberField(String(localized: "Reps"), text: $reps,
                                        entry: Self.reps.starting(at: bout.prescribedReps.map(Double.init)))
                        }
                        if kind.recordsRounds {
                            NumberField(String(localized: "Rounds"), text: $rounds,
                                        entry: Self.rounds.starting(at: bout.prescribedRounds.map(Double.init)))
                        }
                        if kind.recordsLoad {
                            NumberField(String(localized: "Load (kg)"), text: $loadKg,
                                        entry: Self.load.starting(at: bout.prescribedLoadKg))
                            NumberField(String(localized: "Duration (seconds)"), text: $durationSeconds,
                                        entry: Self.seconds.starting(at: bout.prescribedDurationSeconds))
                        }
                        if kind.recordsDistance {
                            NumberField(String(localized: "Distance (m)"), text: $distanceMeters,
                                        entry: Self.meters.starting(at: bout.prescribedDistanceMeters))
                        }
                        if kind.recordsDuration && !kind.recordsLoad {
                            NumberField(String(localized: "Duration (seconds)"), text: $durationSeconds,
                                        entry: Self.seconds.starting(at: bout.prescribedDurationSeconds))
                        }
                    } header: {
                        AlmanacSectionHeader(title: String(localized: "What you did"))
                    } footer: {
                        // The nil rule stated where it is acted on, so a blank
                        // field reads as "not recorded" rather than as a bug.
                        Text("Leave a field blank to record it as not done. A blank is not a zero.")
                    }
                }

                Section("How it went") {
                    NumberField(String(localized: "Elapsed (seconds)"), text: $elapsedSeconds, entry: Self.seconds)
                    NumberField(String(localized: "Average heart rate"), text: $avgHeartRate, entry: .heartRate)
                    Picker("RPE (1–10)", selection: $rpe) {
                        Text("Not recorded").tag(Int?.none)
                        ForEach(1...10, id: \.self) { Text($0, format: .number).tag(Int?.some($0)) }
                    }
                    .accessibilityIdentifier("bout-rpe")
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .almanacModuleSurface()
            .navigationTitle("Bout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(db == nil)
                }
            }
            .editorError($error)
            .onAppear(perform: load)
        }
    }

    // What was done can be zero of what was planned.
    private static let sets = NumberEntry.sets.allowingZero, reps = NumberEntry.reps.allowingZero
    private static let rounds = NumberEntry.rounds.allowingZero, load = NumberEntry.load.allowingZero
    private static let seconds = NumberEntry.seconds.allowingZero, meters = NumberEntry.meters.allowingZero

    private func load() {
        guard !hasLoaded else { return }
        hasLoaded = true
        func text(_ value: Int?) -> String { value.map { NumberEntry.text(Double($0)) } ?? "" }
        func text(_ value: Double?) -> String { value.map(NumberEntry.text) ?? "" }
        sets = text(bout.actualSets)
        reps = text(bout.actualReps)
        loadKg = text(bout.actualLoadKg)
        durationSeconds = text(bout.actualDurationSeconds)
        distanceMeters = text(bout.actualDistanceMeters)
        rounds = text(bout.actualRounds)
        elapsedSeconds = text(bout.elapsedSeconds)
        avgHeartRate = text(bout.avgHeartRate)
        rpe = bout.rpe
        notes = bout.notes ?? ""
    }

    private func save() {
        guard let db else { return }
        do {
            // Read up front, before anything is written. A field that cannot be
            // read is refused, never a silent nil: blanking a load by mistyping
            // it would erase a number that was there. Blank means not recorded.
            func whole(_ entry: NumberEntry, _ text: String, _ name: String) throws -> Int? {
                try entry.number(in: text, named: name).map { Int($0) }
            }
            // A draft carrying only the actuals, with the prescribed group left nil —
            // `updateActuals` writes only the actual columns, so the prescription is
            // untouched whatever this draft holds.
            let draft = WorkoutBoutDraft(
                sessionId: bout.sessionId,
                exerciseCatalogId: bout.exerciseCatalogId,
                sequenceIndex: bout.sequenceIndex,
                prescriptionType: bout.prescriptionType,
                containerType: bout.containerType,
                actualSets: try whole(Self.sets, sets, String(localized: "Sets")),
                actualReps: try whole(Self.reps, reps, String(localized: "Reps")),
                actualLoadKg: try Self.load.number(in: loadKg, named: String(localized: "Load")),
                actualDurationSeconds: try Self.seconds.number(in: durationSeconds, named: String(localized: "Duration")),
                actualDistanceMeters: try Self.meters.number(in: distanceMeters, named: String(localized: "Distance")),
                actualRounds: try whole(Self.rounds, rounds, String(localized: "Rounds")),
                elapsedSeconds: try Self.seconds.number(in: elapsedSeconds, named: String(localized: "Elapsed")),
                avgHeartRate: try whole(.heartRate, avgHeartRate, String(localized: "Average heart rate")),
                rpe: rpe,
                techniqueRating: bout.techniqueRating,
                notes: optionalText(notes.trimmingCharacters(in: .whitespacesAndNewlines))
            )
            let changed = try WorkoutBoutStore(db: db).updateActuals(draft, id: bout.id)
            guard changed else {
                error = String(localized: "That bout no longer exists — it may have been deleted on another screen.")
                return
            }
            onSaved()
            dismiss()
        } catch {
            self.error = String(describing: error)
        }
    }
}
