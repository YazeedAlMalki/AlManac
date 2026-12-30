import AlmanacCore
import SwiftUI

/// Settings → Goal and diet: what the person is aiming for, the diet that
/// splits the calories, and today against both. Reads the database itself, so
/// any screen can link here with nothing but a `db`.
@MainActor
struct GoalAndDietView: View {
    let db: Database

    @State private var current: GoalTargetSnapshot?
    @State private var upcoming: GoalTargetSnapshot?
    @State private var targets: DayTargets?
    @State private var intake = DayIntake()
    @State private var minutes = ""
    @State private var effort: Int?
    @State private var editingGoal = false
    @State private var editingOwn = false
    @State private var stoppingDiet = false
    @State private var error: String?

    private var planner: TargetPlanner { .init(db: db) }

    var body: some View {
        Form {
            if let targets { todaySection(targets) }
            goalSection
            dietSection
            if targets?.trainingTier != nil { trainingSection }
            if targets?[.carbs]?.direction == .cap { carbSection }
            if current != nil {
                Section {
                    NavigationLink("Target history") { TargetHistoryView(db: db) }
                        .accessibilityIdentifier("target-history")
                } footer: {
                    DietReviewNote()
                }
            }
        }
        .navigationTitle("Goal and diet")
        .almanacModuleSurface()
        .onAppear { reload() }
        .sheet(isPresented: $editingGoal, onDismiss: reload) { GoalEditorView(db: db, current: current) }
        .sheet(isPresented: $editingOwn, onDismiss: reload) { OwnTargetsView(db: db, current: current, targets: targets) }
        .confirmationDialog("Stop this diet?", isPresented: $stoppingDiet, titleVisibility: .visible) {
            Button("Stop today") { act { try planner.commit(nil, start: .today) } }
            Button("Stop from tomorrow") { act { try planner.commit(nil, start: .tomorrow) } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Only your calories stay as a target. Past days keep the targets they had.")
        }
        .editorError($error)
    }

    // MARK: - Sections

    private func todaySection(_ targets: DayTargets) -> some View {
        Section {
            ForEach(TargetKind.allCases) { kind in
                TargetRow(kind: kind, target: targets[kind],
                          eaten: intake.amount(of: kind, netCarbs: targets.countsNetCarbs),
                          countsNetCarbs: targets.countsNetCarbs)
            }
            DayTargetNotes(targets: targets, goal: current?.goal)
        } header: {
            Text("Today")
        } footer: {
            if !intake.hasEntries { Text("Nothing logged yet today.") }
        }
    }

    private var goalSection: some View {
        Section {
            if let current {
                LabeledContent("Goal", value: current.goal.title)
                if let weight = current.bodyCompositionTargets[.weight] {
                    LabeledContent("Goal weight", value: String(localized: "\(AlmanacNumber.compact(weight)) kg"))
                }
                Button("Change goal") { editingGoal = true }.accessibilityIdentifier("goal-change")
            } else {
                Text("Set a goal to get a daily calorie target. A diet then splits those calories into carbs, protein and fat.")
                    .foregroundStyle(.secondary)
                Button("Set your goal") { editingGoal = true }.accessibilityIdentifier("goal-set")
            }
        } header: {
            Text("Goal")
        }
    }

    private var dietSection: some View {
        Section {
            LabeledContent("Diet", value: current?.diet?.id.title ?? String(localized: "No diet"))
                .accessibilityIdentifier("diet-current")
            if let upcoming, upcoming.diet?.id != current?.diet?.id {
                Text(upcoming.diet.map { String(localized: "\($0.id.title) starts tomorrow.") }
                     ?? String(localized: "Your diet stops tomorrow."))
                    .accessibilityIdentifier("diet-upcoming")
            }
            NavigationLink(current?.diet == nil ? "Choose a diet" : "Change diet") { DietListView(db: db) }
                .accessibilityIdentifier("diet-choose")
            if current?.diet != nil {
                Button("Use your own numbers") { editingOwn = true }.accessibilityIdentifier("diet-own")
                Button("Stop this diet") { stoppingDiet = true }.accessibilityIdentifier("diet-stop")
            }
        } header: {
            Text("Diet")
        } footer: {
            Text("A diet never changes your calories. It only decides how they are split.")
        }
    }

    private var trainingSection: some View {
        Section {
            NumberField(String(localized: "Minutes"), text: $minutes, entry: Self.minutes, id: "planned-minutes")
            Picker("Effort", selection: $effort) {
                Text("Not specified").tag(Int?.none)
                ForEach(1...10, id: \.self) { Text($0, format: .number).tag(Int?.some($0)) }
            }
            Button("Save plan", action: savePlan).accessibilityIdentifier("planned-save")
        } header: {
            Text("Training planned today")
        } footer: {
            Text("Sets today's carbs until you log a workout. From then on, what you logged counts.")
        }
    }

    private var carbSection: some View {
        Section {
            Picker("Count", selection: Binding(
                get: { current?.carbCountingMode ?? .net },
                set: { mode in act { try planner.setCarbCountingMode(mode) } }
            )) {
                ForEach(CarbCountingMode.allCases) { Text($0.title).tag($0) }
            }
            .accessibilityIdentifier("carb-counting")
        } header: {
            Text("Carb limit")
        } footer: {
            Text("Net carbs are total carbs minus fiber. A change counts from today on.")
        }
    }

    // MARK: - Actions

    private func reload() {
        do {
            let reader = TargetReader(db: db), today = try reader.today()
            current = try planner.current()
            upcoming = try planner.upcoming()
            targets = try reader.targets(on: today)
            intake = try DayIntakeReader(db: db).intake(on: today)
            let plan = try PlannedTrainingStore(db: db).plan(on: today)
            minutes = plan.map { AlmanacNumber.compact(Double($0.minutes)) } ?? ""
            effort = plan?.effort
        } catch { self.error = error.localizedDescription }
    }

    private func act(_ change: () throws -> Void) {
        do { try change(); reload() } catch { self.error = error.localizedDescription }
    }

    private static let minutes = NumberEntry(0...1_440, step: 5, start: 60, whole: true)

    private func savePlan() {
        act {
            let value = try Self.minutes.number(in: minutes, named: String(localized: "Minutes"))
            let plan = value.flatMap { $0 >= 1 ? PlannedTraining(minutes: Int($0), effort: effort) : nil }
            try PlannedTrainingStore(db: db).save(plan, on: TargetReader(db: db).today())
        }
    }
}

extension TargetPlanner {
    init(db: Database) { self.init(db: db, timeModel: TimeModel(timeZone: .current)) }
}

extension TargetReader {
    init(db: Database) { self.init(db: db, timeModel: TimeModel(timeZone: .current)) }
}

extension DayIntakeReader {
    init(db: Database) { self.init(db: db, timeModel: TimeModel(timeZone: .current)) }
}

// MARK: - Shared pieces

/// One target in words, with which side counts: "At most 30 g".
struct TargetRow: View {
    let kind: TargetKind
    /// Nil when the diet does not set one.
    let target: DayTarget?
    /// Nil on a screen that shows only the targets.
    var eaten: IntakeAmount?
    var countsNetCarbs = false

    static func amount(_ value: Double, of kind: TargetKind) -> String {
        let whole = Int(saturating: value.rounded())
        return kind == .calories ? String(localized: "\(whole) kcal") : String(localized: "\(whole) g")
    }

    static func text(_ target: DayTarget, of kind: TargetKind) -> String {
        String(localized: "\(target.direction.word) \(amount(target.value, of: kind))")
    }

    private var title: String {
        kind == .carbs && target?.direction == .cap
            ? (countsNetCarbs ? CarbCountingMode.net : .total).title : kind.title
    }

    /// A food with no number can only add. One with no fiber figure can only
    /// take away, from net carbs.
    static func eatenText(_ eaten: IntakeAmount, of kind: TargetKind) -> String {
        let amount = amount(eaten.amount, of: kind)
        switch (eaten.canBeLess, eaten.canBeMore) {
        case (false, false): return String(localized: "\(amount) eaten")
        case (false, true): return String(localized: "\(amount) eaten, or more")
        case (true, false): return String(localized: "\(amount) eaten, or less")
        case (true, true): return String(localized: "About \(amount) eaten")
        }
    }

    var body: some View {
        LabeledContent {
            VStack(alignment: .trailing) {
                Text(target.map { Self.text($0, of: kind) } ?? String(localized: "No target"))
                if let eaten { Text(Self.eatenText(eaten, of: kind)).font(.caption) }
            }
        } label: {
            Text(title)
            if target?.isOwn == true { Text("Your own number") }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("target-\(kind.rawValue)")
    }
}

/// What a day's numbers need said about them.
struct DayTargetNotes: View {
    let targets: DayTargets
    let goal: GoalKind?

    var body: some View {
        if let tier = targets.trainingTier {
            LabeledContent("Training", value: tier.title).accessibilityIdentifier("target-tier")
        }
        if targets.wasAdjusted {
            Text("Your calorie target is too low for this diet's full split, so part of it was lowered.")
                .accessibilityIdentifier("target-adjusted")
        }
        if let raise = targets.raise {
            VStack(alignment: .leading, spacing: 4) {
                Text("Today's training calls for \(grams(raise.fullCarbs)) of carbs. Your usual \(kcal(raise.usualCalories)) has room for \(grams(raise.carbsThatFit)), so today's calories go up to \(kcal(raise.raisedCalories)).")
                if goal == .cut { Text("A raised day slows weight loss.") }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("target-raised")
        }
    }

    private func grams(_ value: Double) -> String { TargetRow.amount(value, of: .carbs) }
    private func kcal(_ value: Double) -> String { TargetRow.amount(value, of: .calories) }
}

/// On every screen that shows a diet's figures or its advice (BRD §6.3).
struct DietReviewNote: View {
    var body: some View {
        Text("Draft figures and wording, not yet reviewed by a clinician. General information, not medical advice.")
            .accessibilityIdentifier("diet-review-note")
    }
}

// MARK: - Goal

struct GoalEditorView: View {
    let db: Database
    let current: GoalTargetSnapshot?

    @Environment(\.dismiss) private var dismiss
    @State private var goal: GoalKind?
    @State private var activity: ActivityLevel?
    @State private var weight = ""
    @State private var goalWeight = ""
    @State private var ownCalories = ""
    @State private var lastWeight: Double?
    @State private var needsWeight = false
    @State private var error: String?

    private var planner: TargetPlanner { .init(db: db) }

    private var estimate: CalorieEstimate? { goal.flatMap { try? planner.estimate($0, activity: activity) } }

    private var estimatedCalories: Double? {
        if case .calories(let calories) = estimate { return Double(calories) }
        return nil
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Goal", selection: $goal) {
                        Text("Choose").tag(GoalKind?.none)
                        ForEach(GoalKind.allCases) { Text($0.title).tag(GoalKind?.some($0)) }
                    }
                    .accessibilityIdentifier("goal-kind")
                } footer: {
                    if let goal { Text(goal.explanation) }
                }
                Section {
                    Picker("Activity level", selection: $activity) {
                        Text("Choose").tag(ActivityLevel?.none)
                        ForEach(ActivityLevel.allCases) { Text($0.title).tag(ActivityLevel?.some($0)) }
                    }
                    .accessibilityIdentifier("goal-activity")
                } footer: {
                    if let activity { Text(activity.explanation) }
                }
                Section {
                    if needsWeight {
                        NumberField(String(localized: "Weight (kg)"), text: $weight, entry: .weight, id: "goal-weight-now")
                    }
                    NumberField(String(localized: "Goal weight (kg), optional"), text: $goalWeight,
                                entry: .weight.starting(at: lastWeight ?? NumberEntry.weight.value(of: weight)),
                                id: "goal-weight")
                } header: {
                    Text("Weight")
                } footer: {
                    Text("Diets that count grams per kilogram use your goal weight. Without one they follow every weigh-in.")
                }
                Section {
                    if case .calories(let calories) = estimate {
                        LabeledContent("Worked out for you", value: TargetRow.amount(Double(calories), of: .calories))
                            .accessibilityIdentifier("goal-estimate")
                    }
                    NumberField(String(localized: "Your own calories, optional"), text: $ownCalories,
                                entry: .calories.starting(at: estimatedCalories), id: "goal-calories")
                } header: {
                    Text("Daily calories")
                } footer: {
                    if case .missing(let missing) = estimate, !missing.isEmpty {
                        Text("To work out your calories, Almanac still needs: \(missing.map(\.title).formatted(.list(type: .and))). Height, date of birth and sex are in Settings → Profile. You can also type your own calories.")
                            .accessibilityIdentifier("goal-missing")
                    }
                }
            }
            .navigationTitle("Your goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
            .onAppear(perform: load)
            .editorError($error)
        }
    }

    private func load() {
        do {
            lastWeight = try BodyCompositionMeasurementStore(db: db).latestValue(for: "weight")?.value
            needsWeight = lastWeight == nil
        } catch { self.error = error.localizedDescription }
        guard let current else { return }
        goal = current.goal
        activity = ActivityLevel.allCases.first { $0.energyExpenditureMultiplier == current.activityMultiplier }
        goalWeight = current.bodyCompositionTargets[.weight].map(NumberEntry.text) ?? ""
        ownCalories = current.manualCalorieTarget.map { NumberEntry.text(Double($0)) } ?? ""
    }

    private func save() {
        do {
            guard let goal else { throw EditorFailure(message: String(localized: "Choose a goal.")) }
            let now = needsWeight ? try NumberEntry.weight.number(in: weight, named: String(localized: "Weight (kg)")) : nil
            let target = try NumberEntry.weight.number(in: goalWeight, named: String(localized: "Goal weight"))
            let calories = try NumberEntry.calories.number(in: ownCalories, named: String(localized: "Daily calories"))
            // Together, so a refused goal does not leave a weigh-in behind.
            try db.transaction {
                if let now { try planner.logWeight(now) }
                if calories == nil, case .missing = try planner.estimate(goal, activity: activity) {
                    throw EditorFailure(message: String(localized: "Add what is missing, or type your own calories."))
                }
                try planner.setGoal(goal, activity: activity, goalWeightKg: target, ownCalories: calories.map { Int($0) })
            }
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

// MARK: - Own numbers

struct OwnTargetsView: View {
    let db: Database
    let current: GoalTargetSnapshot?
    let targets: DayTargets?

    @Environment(\.dismiss) private var dismiss
    @State private var typed: [TargetKind: String] = [:]
    @State private var error: String?

    private static let kinds: [TargetKind] = [.carbs, .protein, .fat]
    private static let grams = NumberEntry(0...2_000, step: 5, start: 100)

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(Self.kinds) { kind in
                        NumberField(kind.title, text: Binding(get: { typed[kind] ?? "" }, set: { typed[kind] = $0 }),
                                    entry: Self.grams.starting(at: targets?[kind]?.value.rounded()),
                                    id: "own-\(kind.rawValue)")
                    }
                } footer: {
                    Text("Grams a day. A blank field goes back to the diet's number.")
                }
            }
            .navigationTitle("Your own numbers")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save", action: save) }
            }
            .onAppear {
                for kind in Self.kinds {
                    if let own = targets?[kind], own.isOwn { typed[kind] = NumberEntry.text(own.value) }
                }
            }
            .editorError($error)
        }
    }

    private func save() {
        do {
            var own: [TargetKind: Double] = [:]
            for kind in Self.kinds {
                own[kind] = try Self.grams.number(in: typed[kind] ?? "", named: kind.title)
            }
            try TargetPlanner(db: db).setOwnTargets(own)
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

// MARK: - History

/// Every set of targets there has been, newest first. Nothing here can be
/// edited: that is what keeps a past day's targets as they were.
struct TargetHistoryView: View {
    let db: Database
    @State private var rows: [GoalTargetSnapshot] = []
    @State private var error: String?

    var body: some View {
        List {
            ForEach(rows) { row in
                VStack(alignment: .leading, spacing: 4) {
                    Text("From \(LogicalDay(row.effectiveDate).displayText)").font(.headline)
                    Text(summary(row))
                    ForEach(row.overrideDecisions, id: \.target) { decision in
                        Text(sentence(decision)).font(.caption)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .navigationTitle("Target history")
        .almanacModuleSurface()
        .onAppear {
            do { rows = try GoalTargetSnapshotStore(db: db).history() } catch { self.error = error.localizedDescription }
        }
        .editorError($error)
    }

    private func summary(_ row: GoalTargetSnapshot) -> String {
        [row.goal.title, row.diet?.id.title ?? String(localized: "No diet"),
         row.effectiveCalorieTarget.map { TargetRow.amount(Double($0), of: .calories) }]
            .compactMap { $0 }.joined(separator: " · ")
    }

    private func sentence(_ decision: OverrideDecision) -> String {
        let number = TargetRow.amount(decision.value, of: decision.target)
        return switch decision.choice {
        case .keep: String(localized: "Your own \(decision.target.title) number, \(number), was kept.")
        case .drop: String(localized: "Your own \(decision.target.title) number, \(number), was dropped.")
        }
    }
}
