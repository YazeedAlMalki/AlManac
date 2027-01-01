import SwiftUI
import AlmanacCore

/// Quick-add a bout of work against today's ad-hoc session. Which fields
/// are shown is driven entirely by the picked exercise's own
/// `prescriptionType` (§2 of `docs/features/training.md`) — the twelve
/// types disagree about which numbers mean anything, so this never shows a
/// field a type doesn't use.
@MainActor
struct LogBoutView: View {
    @ObservedObject var model: TrainingModel
    @Environment(\.dismiss) private var dismiss
    private let onSaved: () -> Void

    @State private var selectedExercise: ExerciseCatalogEntry?
    /// Pre-chosen when the user arrived by browsing the library rather than by
    /// opening this form cold. Kept in `@State` and applied in `.task` so the
    /// picker, the set/rep fields and the volume readout all agree from the
    /// first frame instead of flashing empty and filling in.
    @State private var preselect: ExerciseCatalogEntry?
    @State private var choosingExercise = false
    @State private var pageFor: ExerciseCatalogEntry?
    @State private var sets = 3
    @State private var reps = 6
    @State private var repeatSets: Int?
    @State private var load = 0.0
    @State private var durationText = ""
    @State private var distanceText = ""
    @State private var roundsText = ""
    @State private var rpe = 5
    @State private var notes = ""
    @State private var error: String?

    /// Sets is a choice from a fixed list, not a free number. No spec anywhere
    /// bounds it — `workoutBout.actualSets` is an unconstrained nullable
    /// INTEGER — so this list is the owner's decision (2026-09-26) and not a
    /// spec rule. A picker also removes the empty-by-default state the old
    /// free-text field had, where forgetting the field logged a silent NULL
    /// instead of a number.
    private static let setChoices = [1, 2, 3, 4, 5]

    /// Reps open at 6 because that is the common working-set default the owner
    /// asked for, and step down to 1. The upper bound is a UI affordance only:
    /// nothing in the spec caps reps, and a stepper needs a closed range, so
    /// this is set well above any real set rather than asserting a limit.
    private static let repRange = 1...999

    init(model: TrainingModel, preselected: ExerciseCatalogEntry? = nil,
         onSaved: @escaping () -> Void = {}) {
        self.model = model
        self.preselect = preselected
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Exercise") {
                    HStack(spacing: 8) {
                        // Two buttons in one row: without a style of its own,
                        // each would answer for the whole row.
                        Button {
                            choosingExercise = true
                        } label: {
                            exerciseRow.contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if let selectedExercise {
                            ExerciseInfoButton(name: selectedExercise.name) { pageFor = selectedExercise }
                                .accessibilityIdentifier("log-exercise-info")
                        }
                    }
                }

                if let selectedExercise {
                    Section("Details") {
                        detailFields(for: selectedExercise.prescriptionType)
                    }
                }

                Section("How did it feel?") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("RPE")
                            Spacer()
                            Text("\(rpe)/10").font(.headline).monospacedDigit()
                        }
                        Slider(value: Binding(get: { Double(rpe) }, set: { rpe = Int($0.rounded()) }),
                               in: 1...10, step: 1)
                    }
                    TextField("Notes (optional)", text: $notes, axis: .vertical)
                }
            }
            .navigationTitle("Log Training")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(selectedExercise == nil)
                }
            }
            .editorError($error)
            // No button on it: this form is where the exercise is being logged.
            .navigationDestination(item: $pageFor) { exercise in
                ExerciseProgressView(model: model, exercise: exercise)
            }
            .sheet(isPresented: $choosingExercise) {
                ExercisePickerView(model: model,
                                   onSelect: { selectedExercise = $0 },
                                   onClose: { choosingExercise = false })
            }
        }
        // Only onto an empty form: a task can run again when a sheet that hid
        // the form closes, and must not undo what was chosen in it.
        .task { if selectedExercise == nil { selectedExercise = preselect } }
    }

    /// Colours are named because a button would tint its text, and the chevron
    /// is drawn because only a navigation link brings its own.
    private var exerciseRow: some View {
        HStack(spacing: 12) {
            if let selectedExercise {
                VStack(alignment: .leading, spacing: 2) {
                    Text(selectedExercise.name)
                        .foregroundStyle(AlmanacPalette.textPrimary)
                    Text(prescriptionTypeName(selectedExercise.prescriptionType))
                        .font(.caption)
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
                .multilineTextAlignment(.leading)
            } else {
                Text("Choose an exercise")
                    .foregroundStyle(AlmanacPalette.textSecondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.forward")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AlmanacPalette.textSecondary)
                .accessibilityHidden(true)
        }
    }

    /// `BoutActuals.shown(for:)` mirrors this table to decide what is saved:
    /// change both together.
    @ViewBuilder
    private func detailFields(for prescriptionType: String) -> some View {
        switch prescriptionType {
        case "reps_load":
            setPicker
            repStepper
            loadStepper
            volumeReadout
        case "reps_bodyweight":
            setPicker
            repStepper
        case "distance":
            NumberField(String(localized: "Distance (m)"), text: $distanceText, entry: .meters)
            optionalSetsField
        case "duration", "time_under_load", "hold_stretch":
            NumberField(String(localized: "Duration (seconds)"), text: $durationText, entry: .seconds)
            optionalSetsField
        case "work_in_time", "rounds_for_time":
            NumberField(String(localized: "Rounds completed"), text: $roundsText, entry: .rounds)
        default:
            Text("Logged as notes and RPE only — \(prescriptionTypeName(prescriptionType)) has no numeric fields yet.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private var setPicker: some View {
        Picker("Sets", selection: $sets) {
            ForEach(Self.setChoices, id: \.self) { Text("\($0)").tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Sets")
        .accessibilityValue("\(sets)")
    }

    private var repStepper: some View {
        Stepper(value: $reps, in: Self.repRange) {
            HStack {
                Text("Reps")
                Spacer()
                Text("\(reps)").font(.body).monospacedDigit()
            }
        }
        .accessibilityValue("\(reps)")
    }

    /// Load steps by 1 kg. The step is a UI affordance like the rep ceiling —
    /// nothing in the specs says what a plate increment is — but 1 kg rather
    /// than 2.5 because fractional plates are common enough that 2.5 would
    /// strand anyone who does not train in 5s. It is a `Stepper` rather than a
    /// field because tapping a weight in is faster than typing it, which was
    /// the point of the request.
    private var loadStepper: some View {
        Stepper(value: $load, in: 0...500, step: 1) {
            HStack {
                Text("Load")
                Spacer()
                Text(load == 0 ? "—" : "\(AlmanacNumber.compact(load)) kg")
                    .font(AlmanacTypography.font(.body).monospacedDigit())
            }
        }
        // Left to itself the row reads "Load, —, Load": both texts, then the
        // control named from them and again by name.
        .accessibilityRepresentation {
            Stepper("Load", value: $load, in: 0...500, step: 1)
                .accessibilityValue(load == 0 ? String(localized: "Not set")
                                    : String(localized: "\(AlmanacNumber.compact(load)) kilograms"))
        }
    }

    /// The load the bout will add to today's total, shown while logging rather
    /// than only afterwards on the dashboard. Only for a type that shows the
    /// load: one typed for an earlier exercise stays in the form, hidden and not
    /// saved. Nothing — not "0 kg" — until a load is set.
    @ViewBuilder
    private var volumeReadout: some View {
        if let tonnage = boutTonnageKg {
            Section {
                HStack {
                    Text("Volume")
                    Spacer()
                    Text("\(AlmanacNumber.compact(tonnage)) kg")
                        .font(AlmanacTypography.font(.data).monospacedDigit())
                }
            } header: {
                Text("This set")
            } footer: {
                Text("Sets × reps × load. This is the tonnage added to today's training total.")
            }
        }
    }

    private var boutTonnageKg: Double? {
        guard load > 0 else { return nil }
        return Double(sets * reps) * load
    }

    /// The repeat count for the types where sets multiply a duration or a
    /// distance (3×400m, 4×30s). Optional there, so the same fixed 1–5 list
    /// applies with a "not repeated" option rather than an empty text field.
    private var optionalSetsField: some View {
        Picker("Repeated", selection: $repeatSets) {
            Text("Not repeated").tag(Int?.none)
            ForEach(Self.setChoices, id: \.self) { Text("\($0)×").tag(Int?.some($0)) }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Sets")
        .accessibilityValue(repeatSets.map { "\($0)" } ?? String(localized: "Not repeated"))
    }

    private func save() {
        guard let selectedExercise else { return }
        // `reps_load` and `reps_bodyweight` always carry the chosen set count;
        // the repeat-multiplier types carry it only when one was chosen.
        let isRepsType = selectedExercise.prescriptionType == "reps_load"
            || selectedExercise.prescriptionType == "reps_bodyweight"
        // Fields hidden by a change of exercise keep their text, so only the
        // ones shown for this exercise are read and saved.
        let shown = BoutActuals(sets: nil, reps: nil, loadKg: nil, durationSeconds: 1, distanceMeters: 1, rounds: 1)
            .shown(for: selectedExercise.prescriptionType)
        do {
            let duration = shown.durationSeconds == nil ? nil
                : try NumberEntry.seconds.number(in: durationText, named: String(localized: "Duration"))
            let distance = shown.distanceMeters == nil ? nil
                : try NumberEntry.meters.number(in: distanceText, named: String(localized: "Distance"))
            let rounds = shown.rounds == nil ? nil
                : try NumberEntry.rounds.number(in: roundsText, named: String(localized: "Rounds"))
            let actuals = BoutActuals(
                sets: isRepsType ? sets : repeatSets, reps: reps, loadKg: load > 0 ? load : nil,
                durationSeconds: duration, distanceMeters: distance, rounds: rounds.map { Int($0) }
            ).shown(for: selectedExercise.prescriptionType)
            try model.logBout(
                exercise: selectedExercise,
                sets: actuals.sets, reps: actuals.reps, loadKg: actuals.loadKg,
                durationSeconds: actuals.durationSeconds, distanceMeters: actuals.distanceMeters,
                rounds: actuals.rounds, rpe: rpe, notes: optionalText(notes))
            onSaved()
            dismiss()
        } catch { self.error = String(describing: error) }
    }
}
