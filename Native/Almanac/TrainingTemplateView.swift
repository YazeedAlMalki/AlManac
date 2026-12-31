import SwiftUI
import AlmanacCore
import Foundation

/// Workout templates — the reusable containers from §3 of the prescription
/// model.
///
/// `PrescribedWorkoutStore` has been in `AlmanacCore` since the schema pass and
/// unreachable from the app. This is the surface for it.
///
/// **A template is exercises, but editable** (owner, 2026-10-06). Since
/// Migration 055 a template holds the exercises it prescribes, with sets, reps
/// and load where it has them, and the Training screen's "Start from a
/// template" copies them onto today's session (`TemplateApplier`). Copied, not
/// referenced: editing a template here never rewrites a session it was applied
/// to.
///
/// **Discontinuing keeps the template.** It is soft-deleted so a past session
/// can still name the one it was done from, which is why a review screen reads
/// discontinued templates on purpose. Hiding it from here while its history still
/// refers to it would make the record unreadable.
@MainActor
struct TrainingTemplateView: View {
    let db: Database?
    /// For the exercise catalogue the editor picks from.
    @ObservedObject var model: TrainingModel

    @State private var templates: [PrescribedWorkoutEntry] = []
    @State private var adding = false
    @State private var editing: PrescribedWorkoutEntry?
    @State private var error: String?
    @State private var readProblem: String?
    /// A template a swipe asked to remove, held until confirmed. The delete is
    /// soft (the footer says so), but the template still leaves the list with no
    /// visible way back, so it asks first.
    @State private var pendingDelete: PrescribedWorkoutEntry?

    var body: some View {
        List {
            if let readProblem {
                Section { AlmanacProblemNote(text: readProblem) }
            }

            Section {
                if templates.isEmpty {
                    Text("No templates yet. A template is a reusable session: its exercises, with sets and reps where you give them, and a shape — straight sets, a circuit, a ladder.")
                        .font(AlmanacTypography.font(.body))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                } else {
                    ForEach(templates) { template in
                        row(template)
                    }
                }
                Button("Add template", systemImage: AlmanacIcon.quickAdd) { adding = true }
                    .disabled(db == nil)
            } header: {
                AlmanacSectionHeader(title: String(localized: "Templates"))
            } footer: {
                Text("Deleting a template keeps it, so a past session can still say which one it came from.")
            }
        }
        .listStyle(.insetGrouped)
        .almanacModuleSurface()
        .navigationTitle("Templates")
        .task { reload() }
        .sheet(isPresented: $adding) {
            TemplateEditor(db: db, model: model, template: nil) { reload() }
        }
        .sheet(item: $editing) { template in
            TemplateEditor(db: db, model: model, template: template) { reload() }
        }
        .almanacDestructiveConfirmation(
            pendingDelete.map { String(localized: "Delete the \($0.name) template?") } ?? "",
            message: String(localized: "It leaves the template list. A past session keeps its record of using it."),
            isPresented: Binding(
                get: { pendingDelete != nil },
                set: { if !$0 { pendingDelete = nil } }
            ),
            confirmTitle: String(localized: "Delete"),
            perform: { if let template = pendingDelete { delete(template); pendingDelete = nil } }
        )
        .editorError($error)
    }

    private func row(_ template: PrescribedWorkoutEntry) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(template.name)
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                Spacer(minLength: 10)
                Text(TrainingContainer(rawValue: template.containerType)?.displayName
                    ?? readable(template.containerType))
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textSecondary)
                    .multilineTextAlignment(.trailing)
            }
            if let notes = template.notes, !notes.isEmpty {
                Text(notes)
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(minHeight: AlmanacMetrics.minimumControl)
        .contentShape(Rectangle())
        .onTapGesture { editing = template }
        .swipeActions(edge: .trailing) {
            Button("Edit") { editing = template }
            Button("Delete", role: .destructive) { pendingDelete = template }
        }
        .contextMenu {
            Button("Edit") { editing = template }
            Button("Delete", role: .destructive) { pendingDelete = template }
        }
    }

    private func delete(_ template: PrescribedWorkoutEntry) {
        guard let db else { return }
        do {
            try PrescribedWorkoutStore(db: db).delete(id: template.id)
            reload()
        } catch {
            self.error = String(describing: error)
        }
    }

    private func reload() {
        guard let db else { return }
        do {
            templates = try PrescribedWorkoutStore(db: db).templates()
            readProblem = nil
        } catch {
            self.error = String(describing: error)
            readProblem = String(localized: "Could not read your templates.")
            templates = []
        }
    }
}

/// Create or edit a template.
///
/// The container is a closed `TrainingContainer` picker, not a free string, so
/// the value can only ever be one of the model's ten. The store validates it
/// too — a typed control the user cannot get wrong and a store that refuses
/// anyway, because the other callers are not this screen.
@MainActor
private struct TemplateEditor: View {
    let db: Database?
    @ObservedObject var model: TrainingModel
    let template: PrescribedWorkoutEntry?
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var container: TrainingContainer = .straightSets
    @State private var notes = ""
    @State private var items: [TemplateItemRow] = []
    @State private var pickingExercise = false
    /// The exercise just chosen, held until the picker has closed.
    @State private var chosenExercise: ExerciseCatalogEntry?
    @State private var editingItem: TemplateItemRow?
    @State private var error: String?

    private var isEditing: Bool { template != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Template") {
                    TextField("Name", text: $name)
                    Picker("Container", selection: $container) {
                        ForEach(TrainingContainer.allCases, id: \.self) { option in
                            Text(option.displayName).tag(option)
                        }
                    }
                    .accessibilityIdentifier("template-container")
                }
                Section {
                    ForEach(items) { item in
                        Button { editingItem = item } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).foregroundStyle(AlmanacPalette.textPrimary)
                                if model.isHidden(item.draft.exerciseCatalogId) { HiddenExerciseNote() }
                                Text(item.summary)
                                    .font(AlmanacTypography.font(.caption))
                                    .foregroundStyle(AlmanacPalette.textSecondary)
                            }
                        }
                        .accessibilityIdentifier("template-item-\(item.draft.exerciseCatalogId)")
                    }
                    .onDelete { items.remove(atOffsets: $0) }
                    .onMove { items.move(fromOffsets: $0, toOffset: $1) }
                    Button("Add exercise", systemImage: "plus") { pickingExercise = true }
                        .accessibilityIdentifier("template-add-exercise")
                } header: {
                    Text("Exercises")
                } footer: {
                    Text("Starting a session from this template copies these into it. The session is yours to change afterwards, and editing the template later does not change a session already started from it.")
                }
                Section("Notes") {
                    TextField("Optional", text: $notes, axis: .vertical)
                        .lineLimit(1...4)
                }
            }
            .almanacModuleSurface()
            .navigationTitle(isEditing ? String(localized: "Edit template") : String(localized: "New template"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(db == nil)
                }
            }
            .editorError($error)
            .onAppear(perform: load)
            .sheet(isPresented: $pickingExercise, onDismiss: editChosenExercise) {
                ExercisePickerView(model: model,
                                   onSelect: { chosenExercise = $0 },
                                   onClose: { pickingExercise = false })
            }
            .sheet(item: $editingItem) { item in
                TemplateItemEditor(model: model, item: item) { saved in
                    if let index = items.firstIndex(where: { $0.id == saved.id }) {
                        items[index] = saved
                    } else {
                        items.append(saved)
                    }
                }
            }
        }
    }

    /// Opens the numbers of the exercise just chosen, once the picker has gone.
    /// Asked for while the picker is still closing, this second sheet could be
    /// lost. After Cancel there is no choice, and nothing opens.
    private func editChosenExercise() {
        guard let exercise = chosenExercise else { return }
        chosenExercise = nil
        editingItem = TemplateItemRow(
            name: exercise.name,
            draft: PrescribedWorkoutItemDraft(exerciseCatalogId: exercise.id,
                                              prescriptionType: exercise.prescriptionType),
            isNew: true)
    }

    private func load() {
        guard let template else { return }
        name = template.name
        container = TrainingContainer(rawValue: template.containerType) ?? .straightSets
        notes = template.notes ?? ""
        guard let db else { return }
        do {
            items = try PrescribedWorkoutStore(db: db).items(of: template.id).map {
                TemplateItemRow(name: model.exerciseName(for: $0.exerciseCatalogId), draft: $0.draft, isNew: false)
            }
        } catch {
            self.error = String(describing: error)
        }
    }

    private func save() {
        guard let db else { return }
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            error = String(localized: "Give the template a name.")
            return
        }
        let cleanNotes = optionalText(notes.trimmingCharacters(in: .whitespacesAndNewlines))
        do {
            let store = PrescribedWorkoutStore(db: db)
            if let template {
                // Returns whether a live template was changed, so a save against
                // one that was deleted elsewhere says so instead of appearing
                // to have worked.
                guard try store.update(id: template.id, name: cleanName,
                                       containerType: container.rawValue, notes: cleanNotes) else {
                    error = String(localized: "That template no longer exists — it may have been deleted on another screen.")
                    return
                }
                try store.setItems(items.map(\.draft), for: template.id)
            } else {
                let id = try store.create(name: cleanName, containerType: container.rawValue, notes: cleanNotes)
                try store.setItems(items.map(\.draft), for: id)
            }
            onSaved()
            dismiss()
        } catch {
            self.error = String(describing: error)
        }
    }
}

/// One exercise in the template editor's list, before it is saved.
private struct TemplateItemRow: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var draft: PrescribedWorkoutItemDraft
    /// True until it has been added to the list once, so the editor says
    /// "Add" rather than "Save".
    var isNew: Bool

    /// "3 × 8 · 60 kg", "30 s", or "No numbers set".
    var summary: String {
        var parts: [String] = []
        if let sets = draft.prescribedSets, let reps = draft.prescribedReps {
            parts.append("\(sets) × \(reps)")
        } else if let sets = draft.prescribedSets {
            parts.append(String(localized: "\(sets) sets"))
        } else if let reps = draft.prescribedReps {
            parts.append(String(localized: "\(reps) reps"))
        }
        if let load = draft.prescribedLoadKg { parts.append(String(localized: "\(AlmanacNumber.compact(load)) kg")) }
        if let seconds = draft.prescribedDurationSeconds { parts.append(String(localized: "\(AlmanacNumber.compact(seconds)) s")) }
        if let meters = draft.prescribedDistanceMeters { parts.append(String(localized: "\(AlmanacNumber.compact(meters)) m")) }
        if let rounds = draft.prescribedRounds { parts.append(String(localized: "\(rounds) rounds")) }
        return parts.isEmpty ? String(localized: "No numbers set") : parts.joined(separator: " · ")
    }
}

/// The planned numbers for one template exercise. Only the fields the
/// exercise's prescription type records are offered; every one is optional,
/// and a blank is stored as nothing, never as zero.
@MainActor
private struct TemplateItemEditor: View {
    let model: TrainingModel
    let item: TemplateItemRow
    let onSave: (TemplateItemRow) -> Void

    @Environment(\.dismiss) private var dismiss
    /// Chosen in place of one no longer in the library; nil keeps the item's.
    @State private var replacement: ExerciseCatalogEntry?
    @State private var choosingReplacement = false
    @State private var sets = ""
    @State private var reps = ""
    @State private var loadKg = ""
    @State private var durationSeconds = ""
    @State private var distanceMeters = ""
    @State private var rounds = ""
    @State private var error: String?

    private var kind: PrescriptionKind? { PrescriptionKind(rawValue: replacement?.prescriptionType ?? item.draft.prescriptionType) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let kind {
                        if kind.recordsReps {
                            NumberField(String(localized: "Sets"), text: $sets, entry: .sets,
                                        id: "template-item-sets")
                            NumberField(String(localized: "Reps"), text: $reps, entry: .reps,
                                        id: "template-item-reps")
                        }
                        if kind.recordsLoad {
                            NumberField(String(localized: "Load (kg)"), text: $loadKg, entry: .load,
                                        id: "template-item-load")
                        }
                        if kind.recordsDuration {
                            NumberField(String(localized: "Duration (seconds)"), text: $durationSeconds, entry: .seconds,
                                        id: "template-item-duration")
                        }
                        if kind.recordsDistance {
                            NumberField(String(localized: "Distance (metres)"), text: $distanceMeters, entry: .meters,
                                        id: "template-item-distance")
                        }
                        if kind.recordsRounds {
                            NumberField(String(localized: "Rounds"), text: $rounds, entry: .rounds,
                                        id: "template-item-rounds")
                        }
                    }
                } header: {
                    Text(replacement?.name ?? item.name)
                } footer: {
                    Text("All optional. Leave a field blank and the session starts without that number.")
                }
                if replacement == nil, model.isHidden(item.draft.exerciseCatalogId) {
                    Section {
                        HiddenExerciseNote()
                        ChooseAnotherExerciseButton { choosingReplacement = true }
                    }
                }
            }
            .almanacModuleSurface()
            .navigationTitle(item.isNew ? "Add exercise" : "Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(item.isNew ? "Add" : "Save", action: save)
                        .accessibilityIdentifier("template-item-save")
                }
            }
            .editorError($error)
            .onAppear(perform: load)
            .sheet(isPresented: $choosingReplacement) {
                ExercisePickerView(model: model,
                                   onSelect: take,
                                   onClose: { choosingReplacement = false })
            }
        }
    }

    private func load() {
        let draft = item.draft
        func text(_ value: Int?) -> String { value.map { NumberEntry.text(Double($0)) } ?? "" }
        func text(_ value: Double?) -> String { value.map(NumberEntry.text) ?? "" }
        sets = text(draft.prescribedSets)
        reps = text(draft.prescribedReps)
        loadKg = text(draft.prescribedLoadKg)
        durationSeconds = text(draft.prescribedDurationSeconds)
        distanceMeters = text(draft.prescribedDistanceMeters)
        rounds = text(draft.prescribedRounds)
    }

    /// Empties what the new exercise does not record, as `swapped(to:)` drops
    /// it: a mistyped number in a field no longer shown would block the save.
    private func take(_ exercise: ExerciseCatalogEntry) {
        replacement = exercise
        let kind = PrescriptionKind(rawValue: exercise.prescriptionType)
        if kind?.recordsReps != true { sets = ""; reps = "" }
        if kind?.recordsLoad != true { loadKg = "" }
        if kind?.recordsDuration != true { durationSeconds = "" }
        if kind?.recordsDistance != true { distanceMeters = "" }
        if kind?.recordsRounds != true { rounds = "" }
    }

    private func save() {
        do {
            // Read before anything changes: a mistyped number must not become
            // a silent blank.
            func whole(_ entry: NumberEntry, _ text: String, _ name: String) throws -> Int? {
                try entry.number(in: text, named: name).map { Int($0) }
            }
            var saved = item
            saved.draft.prescribedSets = try whole(.sets, sets, String(localized: "Sets"))
            saved.draft.prescribedReps = try whole(.reps, reps, String(localized: "Reps"))
            saved.draft.prescribedLoadKg = try NumberEntry.load.number(in: loadKg, named: String(localized: "Load"))
            saved.draft.prescribedDurationSeconds = try NumberEntry.seconds.number(
                in: durationSeconds, named: String(localized: "Duration"))
            saved.draft.prescribedDistanceMeters = try NumberEntry.meters.number(
                in: distanceMeters, named: String(localized: "Distance"))
            saved.draft.prescribedRounds = try whole(.rounds, rounds, String(localized: "Rounds"))
            if let replacement {
                saved.name = replacement.name
                saved.draft = saved.draft.swapped(to: replacement)
            }
            saved.isNew = false
            onSave(saved)
            dismiss()
        } catch {
            self.error = String(describing: error)
        }
    }
}
