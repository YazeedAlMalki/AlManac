import SwiftUI
import AlmanacCore
import UIKit

/// "Choose an exercise", for a sheet: the library's own pages, where tapping an
/// exercise chooses it instead of opening it.
///
/// It brings its own navigation stack, and a choice can be made pages deep in
/// it, where `dismiss` would only go back one page. So a choice calls
/// `onSelect` and then `onClose`, and whoever presented the sheet closes it.
/// Cancel calls `onClose` alone.
///
/// A row's second button opens the exercise's page, which chooses nothing until
/// its own button is tapped.
struct ExercisePickerView: View {
    let model: TrainingModel
    let onSelect: (ExerciseCatalogEntry) -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            ExerciseBrowser(model: model, action: .choose { exercise in
                onSelect(exercise)
                onClose()
            })
            .navigationTitle("Choose Exercise")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { onClose() }
                }
            }
        }
    }
}

/// What tapping an exercise does: the library opens its page, a picker chooses
/// it. On the page itself, what its button does: log it, or choose it.
enum ExerciseRowAction {
    case open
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
    @State private var pageFor: ExerciseCatalogEntry?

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
                                 pageFor: $pageFor)
                }
            }
            if !results.secondary.isEmpty {
                Section("Also works \(muscleDisplayName(muscle))") {
                    ExerciseRows(exercises: results.secondary, model: model, action: action,
                                 pageFor: $pageFor)
                }
            }
        }
        .navigationTitle(muscleDisplayName(muscle))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) { sortMenu }
        }
        .navigationDestination(item: $pageFor) { exercise in
            ExerciseProgressView(model: model, exercise: exercise, action: action)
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
/// row has a second target, the exercise's page; the library's does not, because
/// the row opens it.
struct ExerciseRows: View {
    let exercises: [ExerciseCatalogEntry]
    let model: TrainingModel
    let action: ExerciseRowAction
    /// Set by an info button. The page showing the rows pushes it: a push
    /// has to start from the page that was tapped.
    @Binding var pageFor: ExerciseCatalogEntry?
    /// For a list that mixes muscles, where two exercises can share a name and
    /// their equipment. On one muscle's page it would repeat the title.
    var showsMuscle = false

    var body: some View {
        // The switch is around the loops, not in one: every row of a loop is
        // then the same kind of view, which keeps a list of a thousand lazy.
        switch action {
        case .open:
            ForEach(exercises) { exercise in
                NavigationLink {
                    ExerciseProgressView(model: model, exercise: exercise, action: action)
                } label: {
                    ExerciseRowLabel(exercise: exercise, showsMuscle: showsMuscle)
                }
                .accessibilityIdentifier("exercise-row-\(exercise.id)")
            }
        case .choose(let choose):
            ForEach(exercises) { exercise in
                HStack(spacing: 8) {
                    Button {
                        choose(exercise)
                    } label: {
                        ExerciseRowLabel(exercise: exercise, showsMuscle: showsMuscle)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("exercise-row-\(exercise.id)")
                    ExerciseInfoButton(name: exercise.name) { pageFor = exercise }
                        .accessibilityIdentifier("exercise-history-\(exercise.id)")
                }
            }
        }
    }
}

/// Opens an exercise's page from beside its name.
struct ExerciseInfoButton: View {
    let name: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "info.circle")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(AlmanacPalette.textSecondary)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Details for \(name)")
    }
}

/// An exercise's graphic, its name, and what it is done with; with
/// `showsMuscle`, its main muscle too.
private struct ExerciseRowLabel: View {
    let exercise: ExerciseCatalogEntry
    let showsMuscle: Bool

    /// The line under the name, and how VoiceOver reads it: a comma is a short
    /// pause, where the dot could be read out.
    private var detail: (shown: String, spoken: String)? {
        let equipment = name(of: exercise.equipment, equipmentDisplayName)
        let muscle = showsMuscle ? name(of: exercise.category, muscleDisplayName) : nil
        if let equipment, let muscle {
            return (shown: String(localized: "\(equipment) · \(muscle)"),
                    spoken: String(localized: "\(equipment), \(muscle)"))
        }
        guard let only = equipment ?? muscle else { return nil }
        return (shown: only, spoken: only)
    }

    /// Nil for a value that is missing or blank.
    private func name(of stored: String?, _ displayName: (String) -> String) -> String? {
        tidied(stored).map(displayName)
    }

    var body: some View {
        HStack(spacing: 12) {
            ExercisePicture(path: exercise.graphicPath, side: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name)
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textPrimary)
                if let detail {
                    Text(detail.shown)
                        .font(AlmanacTypography.font(.caption))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                        .accessibilityLabel(detail.spoken)
                }
            }
            // A button centres a name that wraps, unless told otherwise.
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
    }
}

/// An exercise's drawing, at most `side` points a side, in a square that is the
/// same size before the drawing has loaded. It is shrunk to that size off the
/// main thread, so a list of hundreds scrolls without decoding full pictures.
///
/// Every shipped exercise has one (`ExerciseGraphicAudit`), so a square that
/// stays empty is a guard rather than an expected state.
struct ExercisePicture: View {
    let path: String?
    let side: CGFloat

    @Environment(\.displayScale) private var displayScale
    @State private var loaded: UIImage?

    var body: some View {
        let pixels = Int((side * displayScale).rounded(.up))
        ZStack {
            // From the cache first: a row that scrolls back shows it at once.
            if let image = loaded ?? ExercisePictureCache.held(path, pixels: pixels) {
                Image(uiImage: image)
                    // White lines on a clear background vanish on a light
                    // screen, so they take the text colour.
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .foregroundStyle(AlmanacPalette.textPrimary)
            }
        }
        .frame(width: side, height: side)
        .task(id: path) { loaded = await ExercisePictureCache.load(path, pixels: pixels) }
    }
}

/// The small copies. The pictures live in AlmanacCore's resource bundle, not the
/// app's, so `Image(_:)` cannot find them.
private enum ExercisePictureCache {
    private static let cache: NSCache<NSString, UIImage> = {
        let cache = NSCache<NSString, UIImage>()
        // About every row of the library at its 132 pixels.
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    private static func key(_ path: String, _ pixels: Int) -> NSString { "\(pixels) \(path)" as NSString }

    static func held(_ path: String?, pixels: Int) -> UIImage? {
        path.flatMap { cache.object(forKey: key($0, pixels)) }
    }

    static func load(_ path: String?, pixels: Int) async -> UIImage? {
        guard let path else { return nil }
        if let held = held(path, pixels: pixels) { return held }
        return await Task.detached(priority: .userInitiated) {
            guard let small = ExerciseGraphics.image(named: path, maxPixels: pixels) else { return nil }
            let image = UIImage(cgImage: small)
            cache.setObject(image, forKey: key(path, pixels), cost: small.bytesPerRow * small.height)
            return image
        }.value
    }
}

/// Said wherever a template, a program or a page still holds an exercise that has
/// left the library: its name stays, and this is why no list offers it.
struct HiddenExerciseNote: View {
    var body: some View {
        Text("No longer in the library")
            .font(AlmanacTypography.font(.caption))
            .foregroundStyle(AlmanacPalette.textSecondary)
    }
}

struct ChooseAnotherExerciseButton: View {
    let action: () -> Void

    var body: some View {
        Button("Choose another exercise", action: action)
            .accessibilityIdentifier("choose-another-exercise")
    }
}
