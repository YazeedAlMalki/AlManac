import SwiftUI
import AlmanacCore

/// The exercise library as pages inside pages: body area → muscle → exercises.
///
/// The first version was one long list of collapsible sections, which the owner
/// rejected (2026-09-26): with 16 muscles and up to 17 methods each it read as a
/// wall. Each level is its own pushed screen, so a screen only ever answers one
/// question. Equipment was a level of its own until 2026-12-24; it is a filter
/// on a muscle's list now.
struct ExerciseLibraryView: View {
    let model: TrainingModel

    var body: some View {
        ExerciseBrowser(model: model, action: .open)
            .navigationTitle("Exercises")
            .navigationBarTitleDisplayMode(.inline)
    }
}

/// The exercise browser, for the library and for every picker. It reads the
/// catalogue, and says so when it cannot. The screen around it sets the title.
struct ExerciseBrowser: View {
    let model: TrainingModel
    let action: ExerciseRowAction

    /// Nil until the first read.
    @State private var index: Result<ExerciseIndex, any Error>?

    var body: some View {
        // The stack stays while its content changes, so appearing means this
        // screen appeared, not that the list took the spinner's place.
        ZStack {
            switch index {
            case .success(let index)?:
                ExerciseBrowseRoot(index: index, model: model, action: action)
            case .failure?:
                List {
                    AlmanacProblemNote(text: String(localized: "Could not read the exercise catalogue."))
                }
                .almanacModuleSurface()
            case nil:
                ProgressView("Loading exercises")
            }
        }
        .onExerciseIndex(from: model) { index = $0 }
    }
}

extension View {
    /// Hands this page the exercise index each time it comes to the front, and
    /// each time training is logged over it: a sheet that closes makes no page
    /// appear again.
    ///
    /// Not while another page covers it. That page may have been pushed by a
    /// row the new index moves or drops, and SwiftUI does not say that it stays
    /// when its row goes. This page gets the new index on the way back instead.
    func onExerciseIndex(from model: TrainingModel,
                         perform: @escaping (Result<ExerciseIndex, any Error>) -> Void) -> some View {
        modifier(ExerciseIndexReader(model: model, perform: perform))
    }
}

private struct ExerciseIndexReader: ViewModifier {
    @ObservedObject var model: TrainingModel
    let perform: (Result<ExerciseIndex, any Error>) -> Void

    @State private var isInFront = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                isInFront = true
                read()
            }
            .onDisappear { isInFront = false }
            .onChange(of: model.todaysBouts) {
                if isInFront { read() }
            }
    }

    private func read() {
        perform(Result { try model.exerciseIndex() })
    }
}

/// The browser's first screen: a search field, the exercises done last, and the
/// body areas. Typing replaces the last two with one flat list of matches.
struct ExerciseBrowseRoot: View {
    let index: ExerciseIndex
    let model: TrainingModel
    let action: ExerciseRowAction

    @State private var query = ""
    @State private var historyFor: ExerciseCatalogEntry?

    /// Every exercise is in some area, so none means an empty catalogue.
    private var regions: [BodyRegion] {
        BodyRegion.allCases.filter { !index.muscles(in: $0).isEmpty }
    }

    private var isSearching: Bool { query.contains { !$0.isWhitespace } }

    var body: some View {
        List {
            if regions.isEmpty {
                Text("No exercises in the catalogue yet.")
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textSecondary)
            } else if isSearching {
                searchResults
            } else {
                recentlyDone
                Section {
                    ForEach(regions, id: \.self) { region in
                        link(to: region)
                    }
                }
            }
        }
        .accessibilityIdentifier("exercise-catalog")
        // Always shown: a field that waits to be pulled down is one people miss.
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search exercises")
        .navigationDestination(item: $historyFor) { exercise in
            ExerciseProgressView(model: model, exercise: exercise)
        }
        .almanacModuleSurface()
    }

    @ViewBuilder
    private var searchResults: some View {
        let found = index.results(muscle: nil, filter: ExerciseFilter(text: query), sort: .name).primary
        if found.isEmpty {
            Text("No exercises match")
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textSecondary)
        } else {
            ExerciseRows(exercises: found, model: model, action: action, historyFor: $historyFor,
                         showsMuscle: true)
        }
    }

    @ViewBuilder
    private var recentlyDone: some View {
        let recent = index.recent(limit: 5)
        if !recent.isEmpty {
            Section("Recently done") {
                ExerciseRows(exercises: recent, model: model, action: action, historyFor: $historyFor,
                             showsMuscle: true)
            }
        }
    }

    private func link(to region: BodyRegion) -> some View {
        let muscles = index.muscles(in: region)
        return NavigationLink {
            // Chest and Core are one muscle each: a page with one row on it
            // would be a wasted tap.
            if muscles.count == 1 {
                ExerciseListPage(index: index, muscle: muscles[0].muscle, model: model, action: action)
            } else {
                RegionPage(region: region, index: index, model: model, action: action)
            }
        } label: {
            LibraryRow(title: region.displayName, detail: nil, count: index.count(in: region))
        }
        .accessibilityIdentifier("region-\(region.rawValue)")
    }
}

/// Second page: the muscles of one body area.
private struct RegionPage: View {
    let region: BodyRegion
    let index: ExerciseIndex
    let model: TrainingModel
    let action: ExerciseRowAction

    var body: some View {
        List {
            ForEach(index.muscles(in: region), id: \.muscle) { entry in
                NavigationLink {
                    ExerciseListPage(index: index, muscle: entry.muscle, model: model, action: action)
                } label: {
                    LibraryRow(title: muscleDisplayName(entry.muscle),
                               detail: entry.count == 0
                                   ? String(localized: "Nothing here is primarily this muscle")
                                   : nil,
                               count: entry.count)
                }
                .accessibilityIdentifier("muscle-\(entry.muscle)")
            }
        }
        .navigationTitle(region.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .almanacModuleSurface()
    }
}

/// Last page: one exercise — its history and graph, and the way to log it.
/// Putting "Log this" here rather than on the row means a tap on an exercise
/// always does the same thing (open it), and logging is a deliberate second tap.
/// The form opens over this page, which is still there when it closes.
struct ExerciseDetailPage: View {
    let model: TrainingModel
    let exercise: ExerciseCatalogEntry

    @State private var logging = false

    var body: some View {
        ExerciseProgressView(model: model, exercise: exercise)
            .safeAreaInset(edge: .bottom) {
                Button("Log this exercise") { logging = true }
                    .buttonStyle(AlmanacPrimaryButtonStyle())
                    .padding(.horizontal, AlmanacMetrics.screenInset)
                    .padding(.vertical, 12)
                    .background(AlmanacPalette.canvas)
                    .accessibilityIdentifier("log-this-exercise")
            }
            .sheet(isPresented: $logging) {
                LogBoutView(model: model, preselected: exercise)
            }
    }
}

/// One row at any level: a name and how many exercises are underneath it.
private struct LibraryRow: View {
    let title: String
    let detail: String?
    let count: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At the accessibility sizes the count goes underneath: beside it, the
        // name is left a column narrower than its own words.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                if let detail {
                    Text(detail)
                        .font(AlmanacTypography.font(.caption))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Text("\(count)")
                .font(AlmanacTypography.font(.data).monospacedDigit())
                .foregroundStyle(AlmanacPalette.textSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title), \(count) exercises")
        // The label replaces the combined text, and the note with it.
        .accessibilityValue(detail ?? "")
    }
}
