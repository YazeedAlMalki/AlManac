import AlmanacCore
import SwiftUI

/// The body figure on the Body circumferences screen: the figure, its dates,
/// and every part's size in a list for those who cannot tap the figure.
///
/// It is the whole list, with the screen's other rows passed in, so its sheets
/// hang on the list once. On a group of sections SwiftUI gives every section
/// its own copy, and they fight to open.
@MainActor
struct BodyFigureView<Above: View>: View {
    let db: Database
    /// Changes when a reading was added, corrected or removed elsewhere.
    let refresh: Int
    let onLogged: () -> Void
    @ViewBuilder let above: () -> Above

    @State private var ready = false
    @State private var settingUp = false
    @State private var days: [LogicalDay] = []
    @State private var day = 0
    @State private var otherDay = 0
    @State private var comparing = false
    @State private var showsOutline = false
    @State private var showsSides = false
    @State private var values: [FigurePart: FigureValue] = [:]
    @State private var changes: [FigurePart: FigureChange] = [:]
    @State private var drawing: BodyFigureSceneView.Drawing?
    @State private var older: FigureMesh?
    @State private var bodyType: BodyType?
    @State private var question = BodyTypeCheck.Result.nothing
    @State private var opened: OpenedPart?
    @State private var error: String?

    private struct OpenedPart: Identifiable {
        let part: FigurePart
        var id: FigurePart { part }
    }

    private var store: BodyFigureStore { BodyFigureStore(db: db) }
    private var types: BodyTypeStore { BodyTypeStore(db: db) }

    var body: some View {
        List {
            above()
            if ready { figure } else { invitation }
        }
        .task(id: refresh) { reload(keepingDates: true) }
        .sheet(isPresented: $settingUp) {
            BodyFigureSetupView(db: db) { reload(keepingDates: false); onLogged() }
        }
        .sheet(item: $opened) { opened in
            BodyFigurePartSheet(db: db, part: opened.part, value: values[opened.part]) {
                reload(keepingDates: false)
                onLogged()
            }
        }
        .editorError($error)
    }

    private var invitation: some View {
        Section("Body figure") {
            Text("See your measurements on a figure, and how they change between dates.")
            Button("Set up body figure") { settingUp = true }
                .accessibilityIdentifier("figure-set-up")
        }
    }

    @ViewBuilder
    private var figure: some View {
        Section("Body figure") {
            Text("This figure is an estimate, not an accurate picture of your body.")
                .accessibilityIdentifier("figure-label")
            typeQuestion
            if drawing == nil {
                Text("The figure can't be drawn at these sizes. Check the measurements below.")
                    .accessibilityIdentifier("figure-refused")
            } else {
                BodyFigureSceneView(drawing: drawing, outline: showsOutline && comparing ? older : nil) { tapped in
                    opened = OpenedPart(part: showsSides ? tapped : FigurePart(tapped.type))
                }
                .frame(height: 440)
                .listRowInsets(EdgeInsets())
                .accessibilityElement()
                .accessibilityLabel("Body figure. Every part is in the list below.")
                .accessibilityIdentifier("figure-picture")
            }
            dates
            if values.values.contains(where: \.isEstimated) {
                Text("Lighter grey parts are estimated, not measured.")
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.textSecondary)
            }
        }
        Section("Parts") {
            ForEach(FigurePart.all(showSides: showsSides), id: \.self) { part in
                Button { opened = OpenedPart(part: part) } label: { row(part) }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("figure-part-\(part.type.rawValue)\(part.side.map { "-" + $0.rawValue } ?? "")")
            }
        }
        Section("Figure settings") {
            Toggle("Show real left and right", isOn: Binding(get: { showsSides }, set: { setShowsSides($0) }))
                .accessibilityIdentifier("figure-sides")
            Picker("Body type", selection: Binding(get: { bodyType ?? .average }, set: { choose($0) })) {
                ForEach(BodyType.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .accessibilityIdentifier("figure-body-type")
        }
    }

    @ViewBuilder
    private var typeQuestion: some View {
        switch question {
        case .nothing:
            EmptyView()
        case .askForAnotherReading:
            Text("That's quite a change. Want to check it with another reading in a day or two?")
                .accessibilityIdentifier("figure-check-again")
        case .askForNewType:
            Text("Your body fat has changed since you picked your body type. Does it still fit? You can pick another under Figure settings.")
                .accessibilityIdentifier("figure-ask-type")
            Button("Keep my type") {
                attempt { try types.keepCurrent(at: Date()) }
            }
            .accessibilityIdentifier("figure-keep-type")
        }
    }

    @ViewBuilder
    private var dates: some View {
        if days.count > 1 {
            dateSlider(comparing ? "First date" : "Date", $day, id: "figure-date")
            Toggle("Compare two dates", isOn: $comparing)
                .accessibilityIdentifier("figure-compare")
                .onChange(of: comparing) { _, _ in redraw() }
            if comparing {
                dateSlider("Second date", $otherDay, id: "figure-second-date")
                Toggle("Show outline of the older body", isOn: $showsOutline)
                    .accessibilityIdentifier("figure-outline")
            }
        } else if let only = days.last {
            LabeledContent("Date", value: only.figureText)
        }
    }

    private func dateSlider(_ title: LocalizedStringKey, _ index: Binding<Int>, id: String) -> some View {
        VStack(alignment: .leading) {
            LabeledContent(title, value: days.indices.contains(index.wrappedValue) ? days[index.wrappedValue].figureText : "")
            Slider(value: Binding(get: { Double(index.wrappedValue) }, set: { value in
                let new = Int(value.rounded())
                guard new != index.wrappedValue else { return }
                index.wrappedValue = new
                redraw()
            }), in: 0...Double(days.count - 1), step: 1)
            .accessibilityLabel(title)
            .accessibilityValue(days.indices.contains(index.wrappedValue) ? days[index.wrappedValue].figureText : "")
            .accessibilityIdentifier(id)
        }
    }

    private func row(_ part: FigurePart) -> some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading) {
                Text(part.name)
                if let value = values[part] {
                    Text(value.origin)
                        .font(AlmanacTypography.font(.caption))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }
            Spacer()
            VStack(alignment: .trailing) {
                if let value = values[part] { Text(value.sizeText).monospacedDigit() }
                if comparing, let change = changes[part] {
                    Text(change.text)
                        .font(AlmanacTypography.font(.caption))
                        .foregroundStyle(AlmanacPalette.textSecondary)
                }
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }

    // MARK: Loading

    private func reload(keepingDates: Bool) {
        do {
            ready = try store.isSetUp()
            guard ready else { return }
            showsSides = try store.showsSides()
            question = try BodyTypeCheck(db: db).evaluate(now: Date())
            let shown = days.indices.contains(day) ? days[day] : nil, second = days.indices.contains(otherDay) ? days[otherDay] : nil
            let wasLast = day == days.count - 1
            days = try store.history().days()
            day = (keepingDates && !wasLast ? shown.flatMap(days.firstIndex) : nil) ?? days.count - 1
            otherDay = (keepingDates ? second.flatMap(days.firstIndex) : nil) ?? 0
            // One date left has nothing to be compared with, and no switch.
            if days.count < 2 { comparing = false }
            redraw()
        } catch { self.error = error.localizedDescription }
    }

    private func redraw() {
        guard days.indices.contains(day) else { return }
        do {
            // The figure and the list show the later date; the outline is
            // always the earlier one, whichever was picked first.
            let second = comparing && days.indices.contains(otherDay) ? days[otherDay] : days[day]
            let from = min(days[day], second), to = max(days[day], second)
            let history = try store.history()
            values = try history.body(on: to, showSides: showsSides)
            changes = comparing ? try history.differences(from: from, to: to, showSides: showsSides) : [:]
            // Picking a type counts from today, whatever date is shown.
            bodyType = try days.last.flatMap(types.type)
            drawing = try draw(values, on: to).map { body, mesh in
                BodyFigureSceneView.Drawing(mesh: mesh, parts: body.parts,
                                            estimated: Set(values.filter(\.value.isEstimated).keys))
            }
            older = comparing ? try draw(history.body(on: from, showSides: showsSides), on: from)?.1 : nil
        } catch { self.error = error.localizedDescription }
    }

    private func draw(_ values: [FigurePart: FigureValue], on day: LogicalDay) throws -> (FigureBody, FigureMesh)? {
        guard let shape = try store.shape(), let type = try types.type(on: day),
              let height = try ProfileStore(db: db).profile().heightCm else { return nil }
        let body = try FigureBodies.body(shape, type)
        return body.mesh(values.mapValues(\.cm), heightCm: height).map { (body, $0) }
    }

    private func setShowsSides(_ shows: Bool) {
        attempt { try store.setShowsSides(shows) }
    }

    private func choose(_ type: BodyType) {
        attempt { try types.choose(type, at: Date()) }
    }

    private func attempt(_ change: () throws -> Void) {
        do {
            try change()
            reload(keepingDates: true)
        } catch { self.error = error.localizedDescription }
    }
}

@MainActor
extension LogicalDay {
    /// The day as the figure shows it, like "Dec 26, 2026".
    var figureText: String {
        TimeModel(timeZone: .current).start(of: self)?.almanacFormatted(date: .abbreviated, time: .omitted) ?? value
    }
}

/// Bodies already read from their files; each is about 20 ms to read.
@MainActor
enum FigureBodies {
    private struct Key: Hashable { let shape: BiologicalSex, type: BodyType }
    private static var read: [Key: FigureBody] = [:]

    static func body(_ shape: BiologicalSex, _ type: BodyType) throws -> FigureBody {
        let key = Key(shape: shape, type: type)
        if let body = read[key] { return body }
        let body = try FigureBody(sex: shape, bodyType: type)
        read[key] = body
        return body
    }
}

extension FigurePart {
    /// "Arm", or "Arm · left" when sides are shown.
    var name: String {
        switch side {
        case .left: return String(localized: "\(type.title) · left")
        case .right: return String(localized: "\(type.title) · right")
        case nil: return type.title
        }
    }
}

@MainActor
extension FigureValue {
    var sizeText: String {
        String(localized: "\(cm.formatted(.number.precision(.fractionLength(0...1)))) cm")
    }

    var origin: String {
        switch self {
        case .measured(_, let day): return String(localized: "Measured \(day.figureText)")
        case .lastKnown(_, let day): return String(localized: "Last measured \(day.figureText)")
        case .estimated: return String(localized: "Estimated")
        }
    }
}

extension FigureChange {
    var text: String {
        switch self {
        case .cm(let change):
            let number = change.formatted(.number.precision(.fractionLength(0...1)).sign(strategy: .always(includingZero: false)))
            return String(localized: "\(number) cm")
        case .notMeasuredOnBothDates: return String(localized: "Not measured on both dates")
        }
    }
}
