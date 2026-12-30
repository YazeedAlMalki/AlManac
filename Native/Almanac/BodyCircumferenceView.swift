import SwiftUI
import Charts
import AlmanacCore

@MainActor
struct BodyCircumferenceView: View {
    let db: Database
    @ObservedObject var healthModel: HealthModel
    let notificationModel: NotificationModel
    @State private var entries: [BodyMeasurement] = []
    @State private var refresh = 0
    @State private var adding = false
    @State private var editing: BodyMeasurement?
    @State private var error: String?
    @State private var pendingDelete: BodyMeasurement?

    var body: some View {
        BodyFigureView(db: db, refresh: refresh, onLogged: saved) {
            Button("Log circumference") { adding = true }
            // One row, not the list of points: the points and their charts are
            // their own screen, so this screen's recent entries stay where a
            // person (and the UI test) expects them.
            NavigationLink {
                CircumferencePointsView(db: db)
            } label: {
                Label("Points and charts", systemImage: "chart.xyaxis.line")
            }
            .accessibilityIdentifier("circumference-points")
            Text("Centimeters only. Waist can sync with Apple Health; other points are manual.")
            if let problem = healthModel.problem { Text(problem) }
            Section("Recent entries") {
                ForEach(entries.prefix(3)) { entry in
                    CircumferenceEntryRow(entry: entry, onEdit: { editing = entry }, onDelete: { pendingDelete = entry })
                }
                if entries.count > 3 {
                    NavigationLink("See all") {
                        AllCircumferencesView(db: db, onChanged: saved)
                    }
                    .accessibilityIdentifier("circumference-see-all")
                }
            }
        }
        .navigationTitle("Body circumferences")
        .task { reload() }
        .onChange(of: healthModel.lastSynced) { _, _ in reload() }
        .sheet(isPresented: $adding) {
            CircumferenceEditor(db: db, entry: nil, onSaved: saved)
        }
        .sheet(item: $editing) { entry in
            CircumferenceEditor(db: db, entry: entry, onSaved: saved)
        }
        .confirmsCircumferenceDelete($pendingDelete, perform: delete)
        .editorError($error)
    }

    private func reload() {
        do { entries = try BodyMeasurementStore(db: db).recentEntries(limit: 4) }
        catch { self.error = error.localizedDescription }
        refresh += 1
    }

    private func saved() {
        reload()
        Task {
            await remind()
            await healthModel.syncNow()
            reload()
        }
    }

    /// The measuring reminder counts from the last reading, so it is moved now:
    /// whoever stops opening the app is the person it is for, and the next pass
    /// would only come when they open it again.
    private func remind() async { await notificationModel.reconcileNotifications() }

    private func delete(_ entry: BodyMeasurement) {
        do {
            try BodyMeasurementStore(db: db).delete(id: entry.id)
            reload()
            Task { await remind() }
        } catch { self.error = error.localizedDescription }
    }
}

/// One reading, with edit and delete for the ones typed in here.
@MainActor
struct CircumferenceEntryRow: View {
    let entry: BodyMeasurement
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading) {
            Text("\(entry.measurementType.title)\(entry.side.map { " · " + $0.rawValue } ?? ""): \(entry.valueCm.formatted()) cm")
            Text(entry.measuredAt.almanacFormatted(date: .abbreviated, time: .shortened))
            if entry.source == .healthkit { Text("Synced from Health") }
            if let note = entry.note { Text(note) }
        }
        .swipeActions {
            if entry.source == .manual {
                Button("Delete", role: .destructive, action: onDelete)
                Button("Edit", action: onEdit)
            }
        }
        .contextMenu {
            if entry.source == .manual {
                Button("Edit", action: onEdit)
                Button("Delete", role: .destructive, action: onDelete)
            }
        }
    }
}

extension View {
    /// A circumference is a measurement someone took, so every screen that lists
    /// readings asks before removing one.
    func confirmsCircumferenceDelete(_ pending: Binding<BodyMeasurement?>,
                                     perform: @escaping (BodyMeasurement) -> Void) -> some View {
        almanacDestructiveConfirmation(
            pending.wrappedValue.map { String(localized: "Delete this \($0.measurementType.title.lowercased()) reading?") } ?? "",
            message: String(localized: "It is removed from Almanac. A copy already sent to Apple Health is left as it was."),
            isPresented: Binding(get: { pending.wrappedValue != nil }, set: { if !$0 { pending.wrappedValue = nil } }),
            confirmTitle: String(localized: "Delete"),
            perform: { if let entry = pending.wrappedValue { perform(entry); pending.wrappedValue = nil } }
        )
    }
}

@MainActor
struct CircumferenceEditor: View {
    let db: Database
    let entry: BodyMeasurement?
    let onSaved: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var type = BodyMeasurementType.waist
    /// What the picker chose: a built-in point or one the owner named. `type`
    /// follows it for built-ins, because the side rule and the typo guard are
    /// the built-in's.
    @State private var point = CircumferencePoint.builtIn(.waist)
    @State private var points: [CircumferencePoint] = BodyMeasurementType.allCases.map(CircumferencePoint.builtIn)
    @State private var side = BodyMeasurementSide.left
    @State private var trackSides = false
    @State private var value = ""
    @State private var last: Double?
    @State private var note = ""
    @State private var measuredAt = Date()
    @State private var error: String?
    @State private var confirmUnusual = false
    @State private var loaded = false

    var body: some View {
        NavigationStack {
            Form {
                if let entry {
                    Text("\(entry.measurementType.title)\(entry.side.map { " · " + $0.rawValue } ?? "")")
                    Text("Corrections and deletions here do not change previously exported Apple Health samples.")
                } else if loaded && points.isEmpty {
                    // Every built-in hidden and no point of the owner's own:
                    // there is nothing to log to, and a hidden fallback
                    // selection must not be logged to instead.
                    Text("Every point is hidden. Show a point or add one in Points and charts.")
                        .accessibilityIdentifier("circumference-no-points")
                } else {
                    Picker("Measurement", selection: $point) {
                        ForEach(points) { point in
                            Text(point.name).tag(point)
                        }
                    }
                    .accessibilityIdentifier("circumference-type")
                    .onChange(of: point) { _, chosen in
                        if case let .builtIn(builtIn) = chosen { type = builtIn }
                    }
                    if point.isBuiltIn && type.supportsSides && trackSides {
                        Picker("Side", selection: $side) {
                            ForEach(BodyMeasurementSide.allCases, id: \.self) { side in
                                Text(side.rawValue.capitalized).tag(side)
                            }
                        }
                        .accessibilityIdentifier("circumference-side")
                        Text("Log each side as a separate entry.")
                    }
                    DatePicker("Measured at", selection: $measuredAt)
                }
                NumberField(String(localized: "Circumference (cm)"), text: $value,
                            entry: numberEntry.starting(at: last), limits: hasTypoGuard ? .usual : .strict)
                TextField("Note", text: $note, axis: .vertical)
            }
            .navigationTitle(entry == nil ? String(localized: "Log circumference") : String(localized: "Correct circumference"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }.disabled(!loaded || (entry == nil && points.isEmpty))
                }
            }
            .task {
                guard !loaded else { return }
                do {
                    trackSides = try ProfileStore(db: db).profile().bodyMeasurementTrackSides
                    points = try CircumferencePointCatalog(db: db).points()
                    if let first = points.first, !points.contains(point) { point = first }
                    if case let .builtIn(builtIn) = point { type = builtIn }
                    if let entry {
                        type = entry.measurementType
                        value = NumberEntry.text(entry.valueCm)
                        note = entry.note ?? ""
                    }
                    loaded = true
                } catch { self.error = error.localizedDescription }
            }
            .task(id: point) { readLast() }
            .alert("That looks unusually low or high", isPresented: $confirmUnusual) {
                Button("Save anyway") { save(allowUnusual: true) }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Check the measurement and that it is in centimeters.") }
            .editorError($error)
        }
    }

    /// The built-in points ask "save anyway?" about an unusual size. A point
    /// the owner named has no usual size, only one no body part can exceed.
    private var hasTypoGuard: Bool { entry != nil || point.isBuiltIn }

    private var numberEntry: NumberEntry {
        hasTypoGuard ? type.entry : NumberEntry(1...300, step: 0.5, start: 30)
    }

    /// The point's last size, where − and + start.
    private func readLast() {
        guard entry == nil else { return }
        let year = Calendar.current.date(byAdding: .year, value: -1, to: Date()) ?? .distantPast
        last = (try? CircumferencePointCatalog(db: db).series(for: point, from: year, to: Date()))?
            .flatMap(\.values).max { $0.date < $1.date }?.value
    }

    private func save(allowUnusual: Bool = false) {
        // Belt to the disabled Save: a new reading needs a point that is on
        // the owner's list.
        guard entry != nil || points.contains(point) else { return }
        guard let number = NumberEntry.parse(value) else {
            error = String(localized: "Enter a number in centimeters.")
            return
        }
        if !hasTypoGuard, let problem = numberEntry.problem(with: value) {
            error = numberEntry.message(for: problem)
            return
        }
        do {
            let store = BodyMeasurementStore(db: db)
            let cleanNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
            if let entry {
                try store.edit(id: entry.id, valueCm: number, note: cleanNote.isEmpty ? nil : cleanNote,
                               allowUnusualValue: allowUnusual)
            } else {
                try CircumferencePointCatalog(db: db).log(
                    to: point, valueCm: number, at: measuredAt,
                    side: point.isBuiltIn && type.supportsSides && trackSides ? side : nil,
                    note: cleanNote.isEmpty ? nil : cleanNote,
                    allowUnusualValue: allowUnusual)
            }
            onSaved()
            dismiss()
        } catch BodyMeasurementError.unusuallySized { confirmUnusual = true }
        catch { self.error = error.localizedDescription }
    }
}

/// The owner's circumference points, each opening its chart, with the
/// built-ins they can hide and the points they can add (BRD §6.6:
/// "user-definable, charted").
@MainActor
struct CircumferencePointsView: View {
    let db: Database
    @State private var points: [CircumferencePoint] = []
    @State private var hidden: Set<BodyMeasurementType> = []
    @State private var newName = ""
    @State private var error: String?

    var body: some View {
        List {
            Section {
                ForEach(points) { point in
                    NavigationLink {
                        CircumferencePointHistoryView(db: db, point: point)
                    } label: {
                        Text(point.name)
                    }
                    .accessibilityIdentifier("circumference-point-\(point.name)")
                }
            } header: {
                Text("Your points")
            } footer: {
                Text("Hiding a point keeps its readings. Owner points are in centimetres and have no sides.")
            }
            Section("Add a point") {
                TextField("Name, for example wrist", text: $newName)
                    .accessibilityIdentifier("circumference-new-point")
                Button("Add point") { add() }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityIdentifier("circumference-add-point")
            }
            Section("Built-in points") {
                ForEach(BodyMeasurementType.allCases, id: \.self) { type in
                    Toggle(type.title, isOn: Binding(
                        get: { !hidden.contains(type) },
                        set: { setShown(type, $0) }))
                    .accessibilityIdentifier("circumference-show-\(type.rawValue)")
                }
            }
        }
        .navigationTitle("Points and charts")
        .task { reload() }
        .editorError($error)
    }

    private func reload() {
        do {
            let catalog = CircumferencePointCatalog(db: db)
            points = try catalog.points()
            hidden = try catalog.hiddenBuiltIns()
        } catch { self.error = error.localizedDescription }
    }

    private func add() {
        do {
            try CircumferencePointCatalog(db: db).addPoint(name: newName)
            newName = ""
            reload()
        } catch CircumferencePointError.duplicateName {
            error = String(localized: "There is already a point with that name.")
        } catch { self.error = error.localizedDescription }
    }

    private func setShown(_ type: BodyMeasurementType, _ shown: Bool) {
        do {
            try CircumferencePointCatalog(db: db).setHidden(type, !shown)
            reload()
        } catch { self.error = error.localizedDescription }
    }
}

/// One point over the last year: a line per side, and the readings beneath it.
@MainActor
struct CircumferencePointHistoryView: View {
    let db: Database
    let point: CircumferencePoint
    @State private var series: [CircumferenceSeries] = []
    @State private var error: String?

    var body: some View {
        List {
            if series.isEmpty {
                Text("No readings for this point in the last year.")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("circumference-chart-empty")
            } else {
                Section {
                    Chart {
                        ForEach(series, id: \.side) { line in
                            ForEach(line.values, id: \.self) { value in
                                LineMark(x: .value("Date", value.date), y: .value("cm", value.value))
                                    .foregroundStyle(by: .value("Side", sideName(line.side)))
                                PointMark(x: .value("Date", value.date), y: .value("cm", value.value))
                                    .foregroundStyle(by: .value("Side", sideName(line.side)))
                            }
                        }
                    }
                    .frame(height: 200)
                    .accessibilityIdentifier("circumference-chart")
                }
                ForEach(series, id: \.side) { line in
                    Section(sideName(line.side)) {
                        ForEach(line.values.reversed(), id: \.self) { value in
                            HStack {
                                Text(value.date.almanacFormatted(date: .abbreviated, time: .omitted))
                                Spacer()
                                Text("\(value.value.formatted()) cm").monospacedDigit()
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
        .navigationTitle(point.name)
        .task { reload() }
        .editorError($error)
    }

    private func sideName(_ side: BodyMeasurementSide?) -> String {
        switch side {
        case .left: return String(localized: "Left")
        case .right: return String(localized: "Right")
        case nil: return String(localized: "Readings")
        }
    }

    private func reload() {
        let now = Date()
        let yearAgo = Calendar.current.date(byAdding: .year, value: -1, to: now) ?? now
        do {
            series = try CircumferencePointCatalog(db: db).series(
                for: point, from: yearAgo, to: now.addingTimeInterval(60))
        } catch { self.error = error.localizedDescription }
    }
}
