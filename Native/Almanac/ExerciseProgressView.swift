import SwiftUI
import Charts
import AlmanacCore

/// One exercise's logged history over time.
///
/// `ExerciseProgressStore` has been a core-layer query since 2026-09-18 with
/// nothing in the app reaching it; this is the view that consumes it.
///
/// Scope note, because it decides what this screen is allowed to claim: the
/// specs never define an exercise-progress chart. `ExerciseDetailScreen` is
/// "view exercise info", PRs are deferred "Owner decision" (`brd-v1_6.md`), and
/// the only chart in the screen map is the metric-scoped Trends tab. So this
/// exists because the owner asked for it (2026-09-26), and it deliberately
/// plots only what the store actually returns — `actual*` fields, never
/// prescribed ones (`docs/features/training.md` §2) — with no personal-record
/// claim and no per-type "bigger is better" framing. The spec warns that two
/// prescription types progress in *opposite* directions on the same clock
/// (`almanac-tech-spec-v1_0.md` §types), which is exactly the trap a naive
/// "is this going up?" chart falls into.
struct ExerciseProgressView: View {
    @ObservedObject var model: TrainingModel
    let exercise: ExerciseCatalogEntry

    @State private var history = ExerciseHistory()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AlmanacMetrics.sectionGap) {
                header

                if history.readFailed {
                    AlmanacProblemNote(text: String(localized: "Could not read this exercise's history."))
                }

                if let points = history.points {
                    if points.isEmpty {
                        emptyState
                    } else {
                        ExerciseProgressGraphsView(db: model.database, exercise: exercise, history: points)
                        figures
                        AlmanacSectionHeader(title: String(localized: "Logged"), detail: String(localized: "\(history.sessionCount) sessions"))
                        AlmanacCard {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(Array(points.enumerated()), id: \.element.boutId) { index, point in
                                    row(point)
                                    if index < points.count - 1 {
                                        AlmanacRule()
                                    }
                                }
                            }
                        }
                    }
                } else if !history.readFailed {
                    ProgressView("Loading history").frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: AlmanacMetrics.contentWidth, alignment: .leading)
            .padding(.horizontal, AlmanacMetrics.screenInset)
            .padding(.vertical, AlmanacMetrics.cardPadding)
        }
        .scrollIndicators(.hidden)
        .almanacModuleSurface()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { load() }
        // Training can be logged over this page, from its own form or from
        // Quick Log, and a sheet that closes makes no page appear again.
        .onChange(of: model.todaysBouts) { load() }
    }

    private func load() {
        history.read { try model.progress(for: exercise.id) }
    }

    // MARK: - Pieces

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            AlmanacEyebrow(text: String(localized: "What you actually logged"))
            Text(exercise.name)
                .font(AlmanacTypography.font(.screenTitle))
                .foregroundStyle(AlmanacPalette.textPrimary)
            if exercise.isDeleted { HiddenExerciseNote() }
            Text("Every set recorded against this exercise, oldest first. Prescribed numbers are not shown — only what you did.")
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textSecondary)
        }
    }

    private var emptyState: some View {
        // Was a hand-rolled `AlmanacCard` — same padding, background, clip and
        // border, written out again. The only difference was that its 1pt
        // stroke was centred on the edge, so it drew a different-weight rule
        // from every other card in the app.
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

    /// The chart itself now lives in `ExerciseProgressGraphsView`, because the
    /// variant toggle and the second graph belong with it. What stays here is the
    /// load series it shares with `figures`.
    private struct LoadPoint: Identifiable {
        let id: Int64
        let date: String
        let loadKg: Double
    }

    private var loadSeries: [LoadPoint] {
        (history.points ?? []).compactMap { point in
            guard let load = point.actualLoadKg else { return nil }
            return LoadPoint(id: point.boutId, date: point.date, loadKg: load)
        }
    }

    /// Heaviest load and the largest single-session tonnage, stated as maxima
    /// rather than as progress. "Heaviest set" and "most work" are facts about
    /// two specific sessions; they are not claims that either beat the other,
    /// which the spec's opposing-progression warning makes important. Nil —
    /// never zero — when the exercise has no load to multiply, so a bodyweight
    /// exercise does not claim "0 kg".
    @ViewBuilder
    private var figures: some View {
        let heaviest = loadSeries.map(\.loadKg).max()
        let bestTonnage = tonnageSeries.max(by: { $0.value < $1.value })
        if heaviest != nil || bestTonnage != nil {
            AlmanacCard {
                VStack(alignment: .leading, spacing: 0) {
                    if let heaviest {
                        figure(String(localized: "Heaviest load"), String(localized: "\(AlmanacNumber.compact(heaviest)) kg"))
                    }
                    if let best = bestTonnage {
                        figure(String(localized: "Most work in a session"), String(localized: "\(AlmanacNumber.compact(best.value)) kg"))
                        if let session = best.session {
                            Text("on \(session)").font(AlmanacTypography.font(.caption))
                                .foregroundStyle(AlmanacPalette.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private func figure(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(AlmanacTypography.font(.body))
            Spacer(minLength: 12)
            Text(value).font(AlmanacTypography.font(.data).monospacedDigit())
        }
        .padding(.vertical, 8)
    }

    private struct TonnagePoint {
        let value: Double
        let session: String?
    }

    private var tonnageSeries: [TonnagePoint] {
        (history.points ?? []).compactMap { point in
            guard let load = point.actualLoadKg,
                  let sets = point.actualSets,
                  let reps = point.actualReps else { return nil }
            return TonnagePoint(value: Double(sets * reps) * load, session: point.date)
        }
    }

    private func row(_ point: ExerciseProgressPoint) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(point.date)
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textPrimary)
            Spacer(minLength: 12)
            Text(detail(point))
                .font(AlmanacTypography.font(.data).monospacedDigit())
                .foregroundStyle(AlmanacPalette.textSecondary)
        }
        .padding(.vertical, 12)
    }

    private func detail(_ point: ExerciseProgressPoint) -> String {
        if let kind = PrescriptionKind(rawValue: point.prescriptionType), kind != .repsLoad {
            let values = BoutActuals(sets: point.actualSets, reps: point.actualReps, loadKg: point.actualLoadKg,
                                     durationSeconds: point.actualDurationSeconds,
                                     distanceMeters: point.actualDistanceMeters, rounds: point.actualRounds)
            return performanceLabel(kind, values) ?? String(localized: "Not recorded")
        }
        let sets = point.actualSets.map(String.init) ?? "—"
        let reps = point.actualReps.map(String.init) ?? "—"
        let load = point.actualLoadKg.map { String(localized: "\(AlmanacNumber.compact($0)) kg") } ?? "—"
        return "\(sets) × \(reps) @ \(load)"
    }
}
