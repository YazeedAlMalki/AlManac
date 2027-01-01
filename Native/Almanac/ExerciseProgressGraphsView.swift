import SwiftUI
import Charts
import AlmanacCore

/// The two progress graphs of one exercise, how far back they go, and Decision
/// 1's variant toggle.
///
/// **Two graphs, not one.** "Is this getting heavier" and "am I doing more work"
/// are different questions that a single axis answers badly: a user adding reps at
/// a lower weight is doing more and lifting less, and one line cannot say both.
///
/// **Nothing here reads.** The page read the history; `ExerciseGraph` works both
/// graphs out from it, so changing the range or the equipment is instant.
///
/// **Separate/combined is a view, not a setting.** The toggle changes how the same
/// logged bouts are drawn — it never rewrites anything, and it applies to *both*
/// graphs because a graph that disagreed with the one above it would be asking the
/// same question twice with different answers. Combined mode carries
/// `EquipmentVariant.combinedModeFootnote` underneath, because a dumbbell fly and a
/// cable fly drawn as one line invite exactly the comparison the note warns
/// against.
///
/// **Each graph is individually hideable.** Some exercises only ever have one of
/// the two measures — a hold has no reps to count, a bodyweight movement has no
/// load — so a screen that always reserved space for both would show an empty axis
/// as if it were a failed read.
struct ExerciseProgressGraphsView: View {
    /// Oldest first, and never empty: a page with no history has no graphs.
    let history: [ExerciseProgressPoint]
    let today: LogicalDay

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var range: ExerciseHistoryRange
    @State private var mode: EquipmentVariantDisplay = .separate
    @State private var showsWeight = true
    @State private var showsVolume = true

    init(history: [ExerciseProgressPoint], today: LogicalDay) {
        self.history = history
        self.today = today
        // Once, for the page's life: logging again must not move a range that
        // was chosen.
        _range = State(initialValue: .opening(for: history, today: today))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: AlmanacMetrics.sectionGap) {
            controls
            if showsWeight { graph(.weight) }
            if showsVolume { graph(.volume) }
            if mode.showsComparabilityFootnote {
                caption(EquipmentVariant.combinedModeFootnote)
            }
        }
    }

    // MARK: - Controls

    /// How far back, how variants are drawn, and which graphs show. The switches
    /// are separate from the variant choice on purpose: folding them into one
    /// control would make hiding the volume graph look like another variant mode.
    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Range", selection: $range) {
                ForEach(ExerciseHistoryRange.allCases, id: \.self) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("history-range")

            Picker("Equipment variants", selection: $mode) {
                ForEach(EquipmentVariantDisplay.allCases, id: \.self) { option in
                    Text(option.displayName).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("variant-mode")

            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 20))
            layout {
                Toggle("Load", isOn: $showsWeight)
                    .accessibilityIdentifier("show-weight-graph")
                Toggle("Reps performed", isOn: $showsVolume)
                    .accessibilityIdentifier("show-volume-graph")
            }
            .font(AlmanacTypography.font(.label))
        }
    }

    // MARK: - A graph

    private func made(_ which: ProgressGraph, _ range: ExerciseHistoryRange) -> ExerciseGraph {
        ExerciseGraph(of: history, graph: which, mode: mode, range: range, today: today)
    }

    private func graph(_ which: ProgressGraph) -> some View {
        let graph = made(which, range)
        let count = graph.loggedCount
        let ever = range == .all ? count : made(which, .all).loggedCount
        return VStack(alignment: .leading, spacing: 12) {
            AlmanacSectionHeader(title: title(which),
                                 detail: count == 0 ? nil : String(localized: "\(count) logged"))
            if count == 0 {
                Text(ever > 0 ? String(localized: "Nothing logged in this range.")
                     : which == .weight
                     ? String(localized: "No logged load for this exercise. A bodyweight movement has none to plot.")
                     : String(localized: "No logged sets and reps for this exercise to count."))
                    .font(AlmanacTypography.font(.body))
                    .foregroundStyle(AlmanacPalette.textSecondary)
            } else {
                chart(which, series: graph.series)
                if ever == 1 {
                    caption(String(localized: "One session logged so far — a line needs at least two to show a trend."))
                }
                if graph.isThinned {
                    caption(String(localized: "Some older entries are left off this graph. “See all” has every one."))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(which == .weight ? "weight-graph" : "volume-graph")
    }

    private func caption(_ text: String) -> some View {
        Text(text)
            .font(AlmanacTypography.font(.caption))
            .foregroundStyle(AlmanacPalette.textSecondary)
    }

    /// **One ink, distinguished by symbol.** The design system has one measured
    /// colour (`accent`) and three status colours, and status colours are the only
    /// colours allowed to carry judgement — so a variant line drawn in `.warning`
    /// would say "something is wrong with the dumbbell", which is not a claim this
    /// screen can make. Variants are told apart by their legend symbol and named in
    /// the legend, which is enough for the two or three lines this graph ever has.
    private func chart(_ which: ProgressGraph, series: [ProgressGraphSeries]) -> some View {
        let days = Set(series.flatMap(\.points).map(\.date)).compactMap { LogicalDay($0).dayStart }.sorted()
        let ticks = Self.ticks(from: days.first, to: days.last)
        // Months alone would repeat once a line is longer than a year.
        let isLong = days.last?.timeIntervalSince(days.first ?? .now) ?? 0 > 300 * 86_400
        // Full-size dots on a long line would run together into a band.
        let isDense = series.reduce(0) { $0 + $1.points.count } > 40
        return Chart {
            ForEach(series) { line in
                ForEach(line.points) { point in
                    if let day = LogicalDay(point.date).dayStart {
                        LineMark(
                            x: .value(String(localized: "Day"), day),
                            y: .value(axisTitle(which), point.value)
                        )
                        .foregroundStyle(AlmanacPalette.accent)
                        .lineStyle(StrokeStyle(lineWidth: isDense ? 1 : 2))
                        .symbol(by: .value(String(localized: "Equipment"), line.displayName))
                        .symbolSize(isDense ? 10 : 50)
                        PointMark(
                            x: .value(String(localized: "Day"), day),
                            y: .value(axisTitle(which), point.value)
                        )
                        .foregroundStyle(AlmanacPalette.accent)
                        .symbol(by: .value(String(localized: "Equipment"), line.displayName))
                        .symbolSize(isDense ? 10 : 50)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: ticks) { tick in
                AxisGridLine().foregroundStyle(AlmanacPalette.divider)
                AxisValueLabel(format: isLong ? .almanacDateTime.month(.abbreviated).year()
                                              : .almanacDateTime.day().month(.abbreviated),
                               // The last label would otherwise run off the edge.
                               anchor: tick.index > 0 && tick.index == ticks.count - 1 ? .topTrailing : .topLeading)
                    .foregroundStyle(AlmanacPalette.textSecondary)
            }
        }
        .chartYAxis { AxisMarks(position: .leading) }
        // A one-entry legend names the only line there is and adds nothing. In
        // combined mode the legend is hidden outright, because there is one series
        // by construction and the footnote underneath is the caveat that matters.
        .chartLegend(mode == .separate && series.count > 1 ? .visible : .hidden)
        // Labels at the largest sizes overlap each other and squeeze the lines
        // flat. "See all" gives the same figures as text at full size.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .frame(height: 180)
    }

    /// Up to four days, evenly apart from the first to the last. Left to itself
    /// the axis marks hours when a line is a day or two long.
    private static func ticks(from first: Date?, to last: Date?) -> [Date] {
        guard let first, let last else { return [] }
        let calendar = Calendar(identifier: .gregorian)
        let span = calendar.dateComponents([.day], from: first, to: last).day ?? 0
        let gaps = min(3, max(1, span))
        return Set((0...gaps).map { span * $0 / gaps }).sorted().compactMap {
            calendar.date(byAdding: .day, value: $0, to: first)
        }
    }

    // MARK: - Text

    private func title(_ which: ProgressGraph) -> String {
        which == .weight ? String(localized: "Load") : String(localized: "Reps performed")
    }

    private func axisTitle(_ which: ProgressGraph) -> String {
        which == .weight ? String(localized: "Load (kg)") : String(localized: "Reps (sets × reps)")
    }
}
