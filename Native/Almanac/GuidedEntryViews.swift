import AlmanacCore
import SwiftUI

// The controls for a value that can be got wrong by typing it: a number with
// limits and − / +, a date chosen part by part, and sports from a list (owner,
// 2026-12-30). Names, notes and laboratory text copied "exactly as printed"
// stay plain text fields.

// MARK: - Numbers

/// One number: its name, the number, and − / +.
///
/// The number can still be typed, because 82.4 is quicker typed than stepped
/// to. What is wrong with it shows under the field at once, not after Save.
/// The name stays in view: a placeholder goes away with the first digit, which
/// left a filled form reading "175.0" with nothing to say what it was.
struct NumberField: View {
    /// What a number outside the limits means for this field.
    enum Limits {
        /// It cannot be saved.
        case strict
        /// It can, after "Save anyway": the editor asks.
        case usual
    }

    private let title: String
    @Binding private var text: String
    private let entry: NumberEntry
    private let limits: Limits
    private let id: String?

    @Environment(\.dynamicTypeSize) private var typeSize
    @FocusState private var isTyping: Bool

    init(_ title: String, text: Binding<String>, entry: NumberEntry, limits: Limits = .strict, id: String? = nil) {
        self.title = title
        _text = text
        self.entry = entry
        self.limits = limits
        self.id = id
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if typeSize.isAccessibilitySize {
                name
                HStack { field(alignment: .leading); buttons }
            } else {
                HStack(spacing: 10) {
                    name.layoutPriority(1)
                    Spacer(minLength: 0)
                    field(alignment: .trailing).frame(minWidth: 64, maxWidth: 84)
                    buttons
                }
            }
            if let message {
                Text(message)
                    .font(AlmanacTypography.font(.caption))
                    .foregroundStyle(AlmanacPalette.warning)
                    .accessibilityIdentifier((id ?? title) + "-problem")
            }
        }
    }

    private var name: some View {
        // The field and the buttons each say it, so VoiceOver need not say it a
        // third time.
        Text(title).fixedSize(horizontal: false, vertical: true).accessibilityHidden(true)
    }

    private func field(alignment: TextAlignment) -> some View {
        TextField(title, text: $text, prompt: Text(verbatim: "—"))
            .keyboardType(entry.whole ? .numberPad : .decimalPad)
            .multilineTextAlignment(alignment)
            .monospacedDigit()
            // The number sits at the far end of its box, so a tap lands before
            // it and Delete would remove nothing.
            .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { note in
                guard let field = note.object as? UITextField,
                      [.numberPad, .decimalPad].contains(field.keyboardType) else { return }
                DispatchQueue.main.async {
                    field.selectedTextRange = field.textRange(from: field.endOfDocument, to: field.endOfDocument)
                }
            }
            .focused($isTyping)
            .toolbar {
                // A number pad has no key that puts it away. Only the field
                // being typed in adds the button, or a form with five number
                // fields would show five.
                if isTyping {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { isTyping = false }.accessibilityIdentifier("keyboard-done")
                    }
                }
            }
            .accessibilityLabel(title)
            .accessibilityIdentifier(id ?? title)
    }

    private var buttons: some View {
        Stepper {
            Text(title)
        } onIncrement: {
            text = entry.stepped(text, by: 1)
        } onDecrement: {
            text = entry.stepped(text, by: -1)
        }
        .labelsHidden()
        .fixedSize()
        .accessibilityValue(text.isEmpty ? String(localized: "Not set") : text)
        .accessibilityIdentifier((id ?? title) + "-stepper")
    }

    private var message: String? {
        guard let problem = entry.problem(with: text) else { return nil }
        if problem == .outside, limits == .usual { return String(localized: "That looks unusually low or high") }
        return entry.message(for: problem)
    }
}

extension NumberEntry {
    func message(for problem: Problem) -> String {
        let low = Self.text(range.lowerBound), high = Self.text(range.upperBound)
        switch problem {
        case .notANumber: return String(localized: "Enter a number.")
        case .notWhole: return String(localized: "Enter a whole number.")
        case .outside: return String(localized: "Enter a number from \(low) to \(high).")
        }
    }

    /// Nil for a blank field. Anything that cannot be saved is refused with the
    /// field's name: it must never become a silent blank or a zero.
    func number(in text: String, named name: String) throws -> Double? {
        if let problem = problem(with: text) {
            throw EditorFailure(message: "\(name): \(message(for: problem))")
        }
        return value(of: text)
    }

    /// The same, for a field that has to be filled in.
    func required(_ text: String, named name: String) throws -> Double {
        guard let value = try number(in: text, named: name) else {
            throw EditorFailure(message: "\(name): \(message(for: .outside))")
        }
        return value
    }
}

/// One number asked for on its own, where an alert used to hold a bare field:
/// an alert cannot show − / + or what is wrong with the number.
struct NumberSheet: View {
    let title: String
    let field: String
    let note: String?
    let entry: NumberEntry
    /// What goes back to Almanac's own value, when there is one.
    let reset: String?
    /// Nil is the reset.
    let onSave: (Double?) throws -> Void

    @State var text: String
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    NumberField(field, text: $text, entry: entry, id: "number-sheet-field")
                    if let reset {
                        Button(reset) { finish { nil } }.accessibilityIdentifier("number-sheet-reset")
                    }
                } footer: {
                    if let note { Text(note) }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { finish { try entry.required(text, named: field) } }
                        .accessibilityIdentifier("number-sheet-save")
                }
            }
            .editorError($error)
        }
        .presentationDetents([.medium, .large])
    }

    private func finish(_ value: () throws -> Double?) {
        do {
            try onSave(value())
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}

// MARK: - Dates

/// The lists for the parts of a date that `precision` needs. Nothing is filled
/// in for the person: every list opens on "Choose".
struct DatePartPickers: View {
    @Binding var parts: DateParts
    var precision = TimePrecision.day
    /// Starts the identifiers: "birthday" gives "birthday-year".
    let id: String

    private let today = TimeModel(timeZone: .current).logicalDay(Date()).value

    var body: some View {
        if precision.rank >= TimePrecision.year.rank {
            list("Year", $parts.year, parts.years(today: today), id: "year") { NumberDisplay.localized(String($0)) }
        }
        if precision.rank >= TimePrecision.month.rank {
            list("Month", $parts.month, Array(1...12), id: "month") { Self.months[$0 - 1] }
        }
        if precision.rank >= TimePrecision.day.rank {
            list("Day", $parts.day, Array(parts.days), id: "day") { NumberDisplay.localized(String($0)) }
        }
        if precision.rank >= TimePrecision.hour.rank {
            list("Hour", $parts.hour, Array(0...23), id: "hour", twoDigits)
        }
        if precision.rank >= TimePrecision.minute.rank {
            list("Minute", $parts.minute, Array(0...59), id: "minute", twoDigits)
        }
        if precision.rank >= TimePrecision.instant.rank {
            list("Second", $parts.second, Array(0...59), id: "second", twoDigits)
        }
        if precision.rank >= TimePrecision.hour.rank {
            Picker("Time zone on the report", selection: $parts.offset) {
                Text("Not stated").tag("")
                ForEach(offsets, id: \.self) { Text(verbatim: $0 == "Z" ? "UTC" : "UTC" + $0).tag($0) }
            }
            .accessibilityIdentifier(id + "-offset")
        }
    }

    private func list(_ title: LocalizedStringKey, _ selection: Binding<Int?>, _ values: [Int], id part: String,
                      _ label: @escaping (Int) -> String) -> some View {
        Picker(title, selection: selection) {
            Text("Choose").tag(Int?.none)
            ForEach(values, id: \.self) { Text(label($0)).tag(Int?.some($0)) }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("\(id)-\(part)")
    }

    private func twoDigits(_ value: Int) -> String { NumberDisplay.localized(String(format: "%02d", value)) }

    /// With the one stored, however the source wrote it.
    private var offsets: [String] {
        DateParts.offsets + (parts.offset.isEmpty || DateParts.offsets.contains(parts.offset) ? [] : [parts.offset])
    }

    private static let months = Calendar.almanacDisplay.standaloneMonthSymbols
}

// MARK: - Sports

/// The chosen sports, each with a button that removes it, and the list to add
/// from.
struct SportsPicker: View {
    @Binding var sports: [String]

    var body: some View {
        ForEach(sports, id: \.self) { sport in
            HStack {
                Text(SportList.title(of: sport)).accessibilityIdentifier("sport-\(sport)")
                Spacer()
                Button(role: .destructive) {
                    sports.removeAll { $0 == sport }
                } label: {
                    Image(systemName: "minus.circle.fill")
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Remove \(SportList.title(of: sport))")
                .accessibilityIdentifier("sport-remove-\(sport)")
            }
        }
        Picker("Add a sport", selection: Binding(
            get: { String?.none }, set: { if let sport = $0 { sports.append(sport) } }
        )) {
            Text("Choose").tag(String?.none)
            ForEach(SportList.choices(besides: sports), id: \.self) { Text(SportList.title(of: $0)).tag(String?.some($0)) }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("sport-add")
    }
}
