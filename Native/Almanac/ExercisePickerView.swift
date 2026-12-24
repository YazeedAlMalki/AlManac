import SwiftUI
import AlmanacCore
import UIKit

/// A searchable list of catalog exercises. Pushed from `LogBoutView`; pops
/// itself on selection via `onSelect` rather than owning navigation state
/// itself.
///
/// Each row carries a second, separate action: a chevron that opens the
/// exercise's logged history rather than selecting it. Tapping the row still
/// means "log this", which is what the caller came here for, and the history
/// is a look-back rather than part of that choice — so it gets its own target
/// instead of turning every row into a two-in-one control.
struct ExercisePickerView: View {
    let model: TrainingModel
    let exercises: [ExerciseCatalogEntry]
    let onSelect: (ExerciseCatalogEntry) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var historyFor: ExerciseCatalogEntry?

    private var filtered: [ExerciseCatalogEntry] {
        guard !query.isEmpty else { return exercises }
        return exercises.filter { $0.name.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        List {
            if exercises.isEmpty {
                Text("No exercises in the catalog yet.").foregroundStyle(.secondary)
            }
            ForEach(filtered) { exercise in
                HStack(spacing: 8) {
                    Button {
                        onSelect(exercise)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            ExerciseGraphicThumbnail(path: exercise.graphicPath)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.name).foregroundStyle(.primary)
                                Text(readable(exercise.prescriptionType))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("exercise-row-\(exercise.id)")

                    Button {
                        historyFor = exercise
                    } label: {
                        Image(systemName: "chart.xyaxis.line")
                            .font(.system(size: 17, weight: .medium))
                            .foregroundStyle(AlmanacPalette.textSecondary)
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("History for \(exercise.name)")
                    .accessibilityIdentifier("exercise-history-\(exercise.id)")
                }
            }
        }
        .accessibilityIdentifier("exercise-catalog")
        .searchable(text: $query, prompt: "Search exercises")
        .navigationTitle("Choose Exercise")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $historyFor) { exercise in
            ExerciseProgressView(model: model, exercise: exercise)
        }
    }
}

/// What tapping an exercise does: the library opens its page, a picker chooses
/// it.
enum ExerciseRowAction {
    case open(onLog: ((ExerciseCatalogEntry) -> Void)?)
    case choose((ExerciseCatalogEntry) -> Void)
}

/// One muscle's exercises, with filters and a sort order: those it is the main
/// muscle of, then those that also work it.
struct ExerciseListPage: View {
    /// What the page opens with. It keeps its own up to date after that,
    /// because the page that opened it may be holding an older one.
    @State var index: ExerciseIndex
    /// The stored English name.
    let muscle: String
    let model: TrainingModel
    let action: ExerciseRowAction

    @AppStorage("exerciseSort") private var sort: ExerciseSort = .name
    /// Kept by the page, so leaving it forgets the filters.
    @State private var filter = ExerciseFilter()
    @State private var historyFor: ExerciseCatalogEntry?

    var body: some View {
        let results = index.results(muscle: muscle, filter: filter, sort: sort)
        List {
            // In the list, not pinned over it: at the largest text size a
            // pinned bar would take most of the screen.
            Section {
                ExerciseFilterBar(index: index, muscle: muscle, filter: $filter)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listSectionSpacing(.compact)

            if results.primary.isEmpty && results.secondary.isEmpty {
                noMatch
            }
            if !results.primary.isEmpty {
                Section {
                    ExerciseRows(exercises: results.primary, model: model, action: action,
                                 historyFor: $historyFor)
                }
            }
            if !results.secondary.isEmpty {
                Section("Also works \(muscleDisplayName(muscle))") {
                    ExerciseRows(exercises: results.secondary, model: model, action: action,
                                 historyFor: $historyFor)
                }
            }
        }
        .navigationTitle(muscleDisplayName(muscle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { sortMenu }
        }
        .navigationDestination(item: $historyFor) { exercise in
            ExerciseProgressView(model: model, exercise: exercise)
        }
        .almanacModuleSurface()
        .onExerciseIndex(from: model) { read in
            // One that could not be read leaves the list as it was.
            if case .success(let newer) = read { index = newer }
        }
    }

    private var noMatch: some View {
        Section {
            Text("No exercises match")
                .font(AlmanacTypography.font(.body))
                .foregroundStyle(AlmanacPalette.textSecondary)
            Button("Clear filters") { filter = ExerciseFilter() }
                .font(AlmanacTypography.font(.bodyMedium))
                .accessibilityIdentifier("clear-filters")
        }
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort", selection: $sort) {
                ForEach(ExerciseSort.allCases, id: \.self) { order in
                    Text(order.title).tag(order)
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
        }
        .accessibilityValue(sort.title)
        .accessibilityIdentifier("sort-menu")
    }
}

private extension ExerciseSort {
    var title: String {
        switch self {
        case .name: return String(localized: "Name")
        case .recentlyDone: return String(localized: "Recently done")
        case .mostDone: return String(localized: "Most done")
        }
    }
}

/// One row of filter chips. Off, a chip is its filter's name; on, it takes the
/// accent and says what it filters by.
private struct ExerciseFilterBar: View {
    let index: ExerciseIndex
    let muscle: String
    @Binding var filter: ExerciseFilter

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                FilterMenu(title: String(localized: "Equipment"),
                           options: index.equipmentOptions(muscle: muscle, keeping: filter.equipment),
                           name: equipmentDisplayName,
                           selection: $filter.equipment)
                    .accessibilityIdentifier("filter-equipment")
                FilterMenu(title: String(localized: "Type"),
                           options: index.typeOptions(muscle: muscle, keeping: filter.types),
                           name: { PrescriptionKind(rawValue: $0)?.displayName ?? $0 },
                           selection: $filter.types)
                    .accessibilityIdentifier("filter-type")
                Button {
                    filter.doneOnly.toggle()
                } label: {
                    FilterChipLabel(text: String(localized: "Done before"), count: nil,
                                    symbol: filter.doneOnly ? "checkmark" : nil, isOn: filter.doneOnly)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(filter.doneOnly ? .isSelected : [])
                .accessibilityIdentifier("filter-done")
            }
        }
        .scrollIndicators(.hidden)
    }
}

/// A chip that opens a list of values, any number of which can be on.
private struct FilterMenu: View {
    let title: String
    /// Stored English values.
    let options: [String]
    /// A stored value as shown.
    let name: (String) -> String
    @Binding var selection: Set<String>

    var body: some View {
        let chosen = options.filter(selection.contains).map(name)
        Menu {
            ForEach(options, id: \.self) { option in
                Toggle(name(option), isOn: isOn(option))
            }
        } label: {
            FilterChipLabel(text: chosen.count == 1 ? chosen[0] : title,
                            count: chosen.count > 1 ? chosen.count : nil,
                            symbol: "chevron.down", isOn: !chosen.isEmpty)
        }
        // Stays open, so several values take one visit.
        .menuActionDismissBehavior(.disabled)
        .accessibilityLabel(title)
        .accessibilityValue(chosen.formatted(.list(type: .and)))
    }

    private func isOn(_ option: String) -> Binding<Bool> {
        Binding {
            selection.contains(option)
        } set: { on in
            if on { selection.insert(option) } else { selection.remove(option) }
        }
    }
}

private struct FilterChipLabel: View {
    let text: String
    let count: Int?
    let symbol: String?
    let isOn: Bool

    var body: some View {
        HStack(spacing: 6) {
            Text(text)
                .font(AlmanacTypography.font(.body))
            if let count {
                Text("\(count)")
                    .font(AlmanacTypography.font(.data).monospacedDigit())
            }
            if let symbol {
                Image(systemName: symbol)
                    .font(AlmanacTypography.font(.caption))
                    .accessibilityHidden(true)
            }
        }
        .fixedSize()
        .foregroundStyle(isOn ? AlmanacPalette.onAccent : AlmanacPalette.textPrimary)
        .padding(.horizontal, 12)
        .frame(minHeight: AlmanacMetrics.minimumControl)
        .background(isOn ? AlmanacPalette.accent : AlmanacPalette.surfaceMuted, in: Capsule())
        .contentShape(Capsule())
    }
}

/// The rows for some exercises, in the library and in a picker alike. A picker's
/// row has a second target, the exercise's history; the library's does not,
/// because the page it opens is the history.
struct ExerciseRows: View {
    let exercises: [ExerciseCatalogEntry]
    let model: TrainingModel
    let action: ExerciseRowAction
    /// Set by a history button. The page showing the rows pushes it: a push
    /// has to start from the page that was tapped.
    @Binding var historyFor: ExerciseCatalogEntry?

    var body: some View {
        // The switch is around the loops, not in one: every row of a loop is
        // then the same kind of view, which keeps a list of a thousand lazy.
        switch action {
        case .open(let onLog):
            ForEach(exercises) { exercise in
                NavigationLink {
                    ExerciseDetailPage(model: model, exercise: exercise, onPick: onLog)
                } label: {
                    ExerciseRowLabel(exercise: exercise)
                }
                .accessibilityIdentifier("exercise-row-\(exercise.id)")
            }
        case .choose(let choose):
            ForEach(exercises) { exercise in
                HStack(spacing: 8) {
                    Button {
                        choose(exercise)
                    } label: {
                        ExerciseRowLabel(exercise: exercise)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("exercise-row-\(exercise.id)")
                    historyButton(for: exercise)
                }
            }
        }
    }

    private func historyButton(for exercise: ExerciseCatalogEntry) -> some View {
        Button {
            historyFor = exercise
        } label: {
            Image(systemName: "chart.xyaxis.line")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(AlmanacPalette.textSecondary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("History for \(exercise.name)")
        .accessibilityIdentifier("exercise-history-\(exercise.id)")
    }
}

/// An exercise's graphic, its name, and what it is done with.
private struct ExerciseRowLabel: View {
    let exercise: ExerciseCatalogEntry

    private var equipment: String? {
        let stored = exercise.equipment?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return stored.isEmpty ? nil : equipmentDisplayName(stored)
    }

    var body: some View {
        HStack(spacing: 12) {
            ExerciseGraphicThumbnail(path: exercise.graphicPath)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                if let equipment {
                    Text(equipment)
                        .font(AlmanacTypography.font(.caption))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }
            Spacer(minLength: 0)
        }
    }
}

/// The exercise's demonstration graphic, from AlmanacCore's resource bundle.
/// Every shipped exercise has one (`ExerciseGraphicAudit`), so the empty
/// branch is a guard rather than an expected state.
private struct ExerciseGraphicThumbnail: View {
    let path: String?

    var body: some View {
        Group {
            if let image = ExerciseGraphicCache.image(for: path) {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                // `ExerciseGraphicAudit` refuses to launch the app if any
                // exercise lacks a graphic, so this is a belt-and-braces
                // placeholder. It uses the palette rather than a system grey
                // so the "no raw colour outside DesignSystem.swift" rule has
                // no exceptions left.
                AlmanacPalette.surfaceMuted
            }
        }
        .frame(width: 44, height: 44)
    }
}

/// The graphics live in a resource bundle, not the app bundle, so `Image(_:)`
/// cannot find them; decode from the path and cache. 302 rows scroll through
/// this list, so without a cache the same PNGs would be re-decoded on every
/// row appearance.
private enum ExerciseGraphicCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        cache.countLimit = 64
        return cache
    }()

    static func image(for path: String?) -> UIImage? {
        guard let path else { return nil }
        if let cached = cache.object(forKey: path as NSString) { return cached }
        guard let data = ExerciseGraphics.data(named: path),
              let image = UIImage(data: data) else { return nil }
        cache.setObject(image, forKey: path as NSString)
        return image
    }
}
