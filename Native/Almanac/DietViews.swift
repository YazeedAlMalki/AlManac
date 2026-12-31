import AlmanacCore
import SwiftUI

/// The diets, by name and who each one suits. No order of merit, no badges.
@MainActor
struct DietListView: View {
    let db: Database
    @State private var current: DietID?
    @State private var error: String?

    var body: some View {
        List {
            Section {
                ForEach(DietID.allCases) { diet in
                    NavigationLink {
                        DietDetailView(db: db, diet: diet)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(diet.title).font(.headline)
                            Text(diet.whoItSuits).font(.subheadline).foregroundStyle(.secondary)
                            if diet == current { Text("Your diet now").font(.caption) }
                        }
                    }
                    .accessibilityIdentifier("diet-\(diet.rawValue)")
                }
            } footer: {
                DietReviewNote()
            }
        }
        .navigationTitle("Diets")
        .almanacModuleSurface()
        .onAppear {
            do { current = try TargetPlanner(db: db).current()?.diet?.id } catch { self.error = error.localizedDescription }
        }
        .editorError($error)
    }
}

/// One diet with the person's own numbers, its questions, and the way in.
@MainActor
struct DietDetailView: View {
    let db: Database
    let diet: DietID

    @State private var preview: DayTargets?
    @State private var needs: [TargetPlanner.Need] = []
    @State private var goal: GoalKind?
    @State private var isCurrent = false
    @State private var committing = false
    @State private var error: String?

    var body: some View {
        Form {
            Section("Who it suits") { Text(diet.whoItSuits) }
            Section("What it does") { Text(diet.whatItDoes) }
            Section("Where it comes from") { Text(diet.origin) }
            Section {
                if let preview {
                    ForEach(TargetKind.allCases) { kind in
                        TargetRow(kind: kind, target: preview[kind], countsNetCarbs: preview.countsNetCarbs)
                    }
                    DayTargetNotes(targets: preview, goal: goal)
                } else if needs.contains(.goal) {
                    Text("Set a goal first, and your numbers show here.")
                } else if needs.contains(.weight) {
                    Text("This diet counts grams per kilogram. Your numbers show here once Almanac knows your weight.")
                }
            } header: {
                Text("Your numbers today")
            }
            Section("Questions") {
                ForEach(diet.questions) { item in
                    DisclosureGroup {
                        Text(item.answer)
                    } label: {
                        if item.isSafety {
                            Label(item.question, systemImage: "stethoscope")
                        } else {
                            Text(item.question)
                        }
                    }
                }
            }
            Section {
                if isCurrent {
                    Text("Your diet now")
                } else {
                    Button("Start this diet") { committing = true }.accessibilityIdentifier("diet-start")
                }
            } footer: {
                DietReviewNote()
            }
        }
        .navigationTitle(diet.title)
        .almanacModuleSurface()
        .onAppear(perform: reload)
        .sheet(isPresented: $committing, onDismiss: reload) { DietCommitView(db: db, diet: diet) }
        .editorError($error)
    }

    private func reload() {
        do {
            let planner = TargetPlanner(db: db), current = try planner.current()
            needs = try planner.needs(for: diet)
            preview = try planner.preview(diet)
            goal = current?.goal
            // A diet that is about to stop can still be started again.
            isCurrent = try current?.diet?.id == diet && planner.upcoming().map { $0.diet?.id == diet } != false
        } catch { self.error = error.localizedDescription }
    }
}

/// When it starts, what happens to the person's own numbers, and a weight if
/// there is none. Starting here is the confirmation; nothing asks again.
@MainActor
struct DietCommitView: View {
    let db: Database
    let diet: DietID

    @Environment(\.dismiss) private var dismiss
    @State private var needs: [TargetPlanner.Need] = []
    @State private var own: [TargetPlanner.OwnTarget] = []
    @State private var preview: DayTargets?
    @State private var goal: GoalKind?
    @State private var start: DietStart?
    @State private var choices: [TargetKind: OverrideDecision.Choice] = [:]
    @State private var weight = ""
    @State private var settingGoal = false
    @State private var error: String?

    private var planner: TargetPlanner { .init(db: db) }

    private var isReady: Bool {
        start != nil && own.allSatisfy { choices[$0.kind] != nil } && !needs.contains(.goal)
            && (!needs.contains(.weight) || NumberEntry.weight.value(of: weight) != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                if needs.contains(.goal) {
                    Section {
                        Text("A diet splits the calories your goal sets, so the goal comes first.")
                        Button("Set your goal") { settingGoal = true }.accessibilityIdentifier("commit-goal")
                    }
                } else {
                    if needs.contains(.weight) {
                        Section {
                            NumberField(String(localized: "Weight (kg)"), text: $weight, entry: .weight,
                                        id: "commit-weight")
                        } footer: {
                            Text("This diet counts grams per kilogram, so it needs your weight.")
                        }
                    }
                    Section {
                        Picker("When", selection: $start) {
                            ForEach(DietStart.allCases) { Text($0.title).tag(DietStart?.some($0)) }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    } header: {
                        Text("When")
                    } footer: {
                        Text("Starting today judges all of today by the new diet, with what you already logged.")
                    }
                    if !own.isEmpty { ownSection }
                    if let preview, preview.wasAdjusted || preview.raise != nil {
                        Section { DayTargetNotes(targets: preview, goal: goal) }
                    }
                }
            }
            .navigationTitle(diet.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start", action: commit).disabled(!isReady).accessibilityIdentifier("commit-start")
                }
            }
            .onAppear(perform: reload)
            .sheet(isPresented: $settingGoal, onDismiss: reload) { GoalEditorView(db: db, current: nil) }
            .editorError($error)
        }
    }

    private var ownSection: some View {
        Section {
            ForEach(own) { target in
                VStack(alignment: .leading) {
                    Text("\(target.kind.title): yours is \(TargetRow.amount(target.value, of: target.kind))")
                    if let calculated = target.calculated {
                        Text("This diet works out \(TargetRow.amount(calculated, of: target.kind))").font(.caption)
                    }
                    Picker(target.kind.title, selection: Binding(
                        get: { choices[target.kind] }, set: { choices[target.kind] = $0 }
                    )) {
                        ForEach(OverrideDecision.Choice.allCases) { Text($0.title).tag(OverrideDecision.Choice?.some($0)) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("commit-own-\(target.kind.rawValue)")
                }
            }
        } header: {
            Text("Your own numbers")
        }
    }

    private func reload() {
        do {
            needs = try planner.needs(for: diet)
            own = try planner.ownTargets(against: diet)
            preview = try planner.preview(diet)
            goal = try planner.current()?.goal
        } catch { self.error = error.localizedDescription }
    }

    private func commit() {
        do {
            guard let start else { return }
            let kilograms = needs.contains(.weight) ? NumberEntry.weight.value(of: weight) : nil
            try db.transaction {
                if let kilograms { try planner.logWeight(kilograms) }
                try planner.commit(diet, start: start, choices: choices)
            }
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
