import SwiftUI
import AlmanacCore

/// One exercise's page: its picture, what it is, and its logged history.
///
/// The same page from the library, a picker, the log form and a logged bout;
/// only the button at the bottom differs (`action`). The picture and the facts
/// come with the exercise and show at once. The history is read once, off the
/// main thread, and the graphs, the figures and the entries all come from that.
///
/// Scope note, because it decides what this screen is allowed to claim: it shows
/// only what was logged — `actual*` fields, never prescribed ones
/// (`docs/features/training.md` §2) — with no personal-record claim and no
/// per-type "bigger is better" framing. The spec warns that two prescription
/// types progress in *opposite* directions on the same clock
/// (`almanac-tech-spec-v1_0.md` §types), which is exactly the trap a naive
/// "is this going up?" chart falls into.
struct ExerciseProgressView: View {
    @ObservedObject var model: TrainingModel
    let exercise: ExerciseCatalogEntry
    /// What the button at the bottom does: log this exercise, or choose it. Nil
    /// for a page that is only looked at.
    var action: ExerciseRowAction?

    @State private var history = ExerciseHistory()
    @State private var alsoWorks: [String] = []
    @State private var logging = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AlmanacMetrics.sectionGap) {
                // One no longer in the library has no picture.
                if !exercise.isDeleted, let path = exercise.graphicPath {
                    ExercisePicture(path: path, side: 200)
                        .accessibilityElement()
                        .accessibilityAddTraits(.isImage)
                        .accessibilityLabel("Drawing of \(exercise.name)")
                        .accessibilityIdentifier("exercise-picture")
                        .frame(maxWidth: .infinity)
                }
                header
                facts
                historySection
            }
            .frame(maxWidth: AlmanacMetrics.contentWidth, alignment: .leading)
            .padding(.horizontal, AlmanacMetrics.screenInset)
            .padding(.vertical, AlmanacMetrics.cardPadding)
        }
        .scrollIndicators(.hidden)
        .almanacModuleSurface()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { actionButton }
        .sheet(isPresented: $logging) {
            LogBoutView(model: model, preselected: exercise)
        }
        // Again when training is logged over this page, from its own form or
        // from Quick Log: a sheet that closes makes no page appear again.
        .task(id: model.todaysBouts) {
            let read = await model.page(for: exercise.id)
            // A newer read is on its way.
            guard !Task.isCancelled else { return }
            history.read { try read.get().points }
            if case .success(let page) = read { alsoWorks = page.alsoWorks }
        }
    }

    // MARK: - What it is

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(exercise.name)
                .font(AlmanacTypography.font(.screenTitle))
                .foregroundStyle(AlmanacPalette.textPrimary)
            Text(kind)
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textSecondary)
            if exercise.isDeleted { HiddenExerciseNote() }
        }
    }

    private var kind: String {
        let type = prescriptionTypeName(exercise.prescriptionType)
        guard let equipment = tidied(exercise.equipment) else { return type }
        return String(localized: "\(equipmentDisplayName(equipment)) · \(type)")
    }

    @ViewBuilder
    private var facts: some View {
        let main = tidied(exercise.category)
        if main != nil || !alsoWorks.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                if let main { fact(String(localized: "Main muscle"), muscleDisplayName(main)) }
                if !alsoWorks.isEmpty {
                    fact(String(localized: "Also works"),
                         alsoWorks.map(muscleDisplayName).formatted(.list(type: .and)))
                        .accessibilityIdentifier("exercise-also-works")
                }
            }
        }
    }

    private func fact(_ label: String, _ value: String) -> some View {
        SideBySide {
            Text(label)
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textSecondary)
        } trailing: {
            Text(value)
                .font(AlmanacTypography.font(.bodyMedium))
                .foregroundStyle(AlmanacPalette.textPrimary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - What was logged

    @ViewBuilder
    private var historySection: some View {
        if history.readFailed {
            AlmanacProblemNote(text: String(localized: "Could not read this exercise's history."))
        }
        if let points = history.points {
            if points.isEmpty {
                emptyState
            } else {
                ExerciseProgressGraphsView(history: points, today: model.today)
                figures
                entries(points)
            }
        } else if !history.readFailed {
            ProgressView("Loading history").frame(maxWidth: .infinity)
        }
    }

    private var emptyState: some View {
        AlmanacCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("No history yet")
                    .font(AlmanacTypography.font(.sectionTitle))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                // One no longer in the library cannot be logged anew.
                if !exercise.isDeleted {
                    Text("Log this exercise and its load, reps and sets start charting here. Nothing is charted until you record something.")
                        .font(AlmanacTypography.font(.body))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// Heaviest load and the largest single-session tonnage, stated as maxima
    /// rather than as progress. "Heaviest load" and "most work" are facts about
    /// two specific sessions; they are not claims that either beat the other,
    /// which the spec's opposing-progression warning makes important. Nil —
    /// never zero — when the exercise has no load to multiply, so a bodyweight
    /// exercise does not claim "0 kg".
    ///
    /// Of everything logged, whatever range the graphs above are on, and headed
    /// so.
    @ViewBuilder
    private var figures: some View {
        let heaviest = history.heaviestLoadKg
        let most = history.mostWork
        if heaviest != nil || most != nil {
            VStack(alignment: .leading, spacing: 12) {
                AlmanacSectionHeader(title: String(localized: "All time"))
                AlmanacCard {
                    VStack(alignment: .leading, spacing: 0) {
                        if let heaviest {
                            figure(String(localized: "Heaviest load"), String(localized: "\(AlmanacNumber.compact(heaviest)) kg"))
                        }
                        if let most {
                            figure(String(localized: "Most work in a session"), String(localized: "\(AlmanacNumber.compact(most.kilograms)) kg"))
                            Text("on \(LogicalDay(most.date).displayText)")
                                .font(AlmanacTypography.font(.caption))
                                .foregroundStyle(AlmanacPalette.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private func figure(_ label: String, _ value: String) -> some View {
        SideBySide {
            Text(label).font(AlmanacTypography.font(.body))
        } trailing: {
            Text(value).font(AlmanacTypography.font(.data).monospacedDigit())
        }
        .padding(.vertical, 8)
    }

    /// The last few, the newest first. Every one is a page of its own, so a long
    /// history does not make this page long.
    private func entries(_ points: [ExerciseProgressPoint]) -> some View {
        let shown = 5
        let latest = Array(points.suffix(shown).reversed())
        return VStack(alignment: .leading, spacing: 12) {
            if points.count > shown {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("Last \(shown) entries")
                        .font(AlmanacTypography.font(.sectionTitle))
                        .foregroundStyle(AlmanacPalette.textPrimary)
                    Spacer(minLength: 16)
                    NavigationLink("See all") {
                        ExerciseEntriesPage(name: exercise.name, points: points,
                                            sessionCount: history.sessionCount)
                    }
                    .font(AlmanacTypography.font(.bodyMedium))
                    .frame(minHeight: 44)
                    .accessibilityIdentifier("exercise-see-all")
                }
            } else {
                AlmanacSectionHeader(title: String(localized: "Logged"),
                                     detail: String(localized: "\(history.sessionCount) sessions"))
            }
            AlmanacCard {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(latest, id: \.boutId) { point in
                        ExerciseEntryRow(point: point).padding(.vertical, 12)
                        if point.boutId != latest.last?.boutId { AlmanacRule() }
                    }
                }
            }
        }
    }

    // MARK: - The button

    @ViewBuilder
    private var actionButton: some View {
        // An exercise no longer in the library can be neither logged nor chosen.
        if let action, !exercise.isDeleted {
            Group {
                switch action {
                case .open:
                    Button("Log this exercise") { logging = true }
                        .accessibilityIdentifier("log-this-exercise")
                case .choose(let choose):
                    Button("Choose this exercise") { choose(exercise) }
                        .accessibilityIdentifier("choose-this-exercise")
                }
            }
            .buttonStyle(AlmanacPrimaryButtonStyle())
            .padding(.horizontal, AlmanacMetrics.screenInset)
            .padding(.vertical, 12)
            .background(AlmanacPalette.canvas)
        }
    }
}

/// Everything logged for one exercise, the newest first. A `List`, so rows are
/// made as they scroll into view.
private struct ExerciseEntriesPage: View {
    let name: String
    /// Oldest first, as read.
    let points: [ExerciseProgressPoint]
    let sessionCount: Int

    var body: some View {
        List {
            Section {
                ForEach(points.reversed(), id: \.boutId) { ExerciseEntryRow(point: $0) }
            } header: {
                Text("\(sessionCount) sessions")
            } footer: {
                Text("Every set recorded against this exercise, newest first. Prescribed numbers are not shown — only what you did.")
            }
        }
        .accessibilityIdentifier("exercise-entries")
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
        .almanacModuleSurface()
    }
}

/// One logged entry: its day, and what was done.
private struct ExerciseEntryRow: View {
    let point: ExerciseProgressPoint

    var body: some View {
        SideBySide {
            Text(LogicalDay(point.date).displayText)
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textPrimary)
        } trailing: {
            Text(detail)
                .font(AlmanacTypography.font(.data).monospacedDigit())
                .foregroundStyle(AlmanacPalette.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var detail: String {
        if let kind = PrescriptionKind(rawValue: point.prescriptionType), kind != .repsLoad {
            let values = BoutActuals(sets: point.actualSets, reps: point.actualReps, loadKg: point.actualLoadKg,
                                     durationSeconds: point.actualDurationSeconds,
                                     distanceMeters: point.actualDistanceMeters, rounds: point.actualRounds)
            return performanceLabel(kind, values) ?? String(localized: "Not recorded")
        }
        func number(_ value: Int?) -> String { value.map { NumberDisplay.localized(String($0)) } ?? "—" }
        let load = point.actualLoadKg.map { String(localized: "\(AlmanacNumber.compact($0)) kg") } ?? "—"
        return "\(number(point.actualSets)) × \(number(point.actualReps)) @ \(load)"
    }
}

/// Two texts at the ends of a line; one above the other at the accessibility
/// sizes, where neither would have room.
private struct SideBySide<Leading: View, Trailing: View>: View {
    @ViewBuilder let leading: Leading
    @ViewBuilder let trailing: Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                leading
                trailing
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                leading
                Spacer(minLength: 12)
                trailing.multilineTextAlignment(.trailing)
            }
        }
    }
}
