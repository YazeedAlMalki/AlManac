import SwiftUI
import AlmanacCore

/// Log what was actually drunk.
///
/// This screen used to be water-only: three volume presets, a free-text
/// amount, and a note. `HydrationLoggingService`, `CatalogDrinks` and the
/// `hydration_drink` table have been built and tested in `AlmanacCore` since
/// Migration013 with calories, sodium, sugar, volume scaling, duplicate-tap
/// detection and a provenance qualifier — and none of it was reachable from
/// here. The owner asked for other drinks counted with their calories
/// (2026-09-26); this is that.
///
/// The qualifier is not optional in the UI. `CatalogDrinks` states plainly:
/// "Do not present these as measured anywhere in the UI without that qualifier
/// visible." A catalog can of cola is a typical value for a named product, not
/// a cited composition figure, and this screen says which of the two the user
/// is looking at rather than letting a number imply either.
struct HydrationLoggingView: View {
    @ObservedObject var model: HydrationModel
    @Environment(\.dismiss) private var dismiss
    @State private var selected: Drink?
    @State private var amountText = ""
    @State private var note = ""
    @State private var error: String?
    /// The drink just saved, when the service had something to note about it.
    /// From then on the sheet can only be read and closed, or the drink deleted.
    @State private var saved: DrinkLoggingResult?
    @State private var confirmingDelete = false
    @State private var addingDrink = false
    @State private var editingCaffeine = false
    /// Loaded once on appear. `allDrinks()` reads `hydration_drink`, so
    /// computing it from two computed properties would query the database
    /// twice per render.
    @State private var drinks: [Drink] = []
    private let onSaved: () -> Void

    init(model: HydrationModel, onSaved: @escaping () -> Void = {}) {
        self.model = model
        self.onSaved = onSaved
    }

    var body: some View {
        NavigationStack {
            Form {
                // The note takes the form's place rather than joining it. Under
                // the drink list it was out of sight, so a saved drink looked
                // as if nothing had happened; and nothing left in the form
                // could change the drink any more.
                if let saved {
                    savedSection(saved.warnings)
                } else {
                    drinkSection
                    if selected != nil { amountSection }
                    nutritionSection
                    Section("Note") {
                        TextField("Optional", text: $note, axis: .vertical)
                    }
                }
            }
            .navigationTitle("Log a drink")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                // Done takes Cancel's place, not Log's, as in the digestion
                // sheet: a quick second press on Log would land on it and close
                // the note unread.
                ToolbarItem(placement: .cancellationAction) {
                    if saved == nil {
                        Button("Cancel") { dismiss() }
                    } else {
                        Button("Done", action: finish)
                    }
                }
                if saved == nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Log", action: save).disabled(selected == nil)
                    }
                }
            }
            // Done also tells the screen behind to read the day again.
            .interactiveDismissDisabled(saved != nil)
            .almanacDestructiveConfirmation(
                String(localized: "Delete this entry?"),
                message: String(localized: "It is removed from today's water total. A copy already sent to Apple Health is left as it was."),
                isPresented: $confirmingDelete,
                confirmTitle: String(localized: "Delete"),
                perform: deleteSaved
            )
            .sheet(isPresented: $addingDrink) {
                CustomDrinkView(model: model) { drink in
                    drinks = model.allDrinks()
                    selected = drink
                    amountText = NumberEntry.text(drink.volumeMilliliters.rounded())
                    addingDrink = false
                }
            }
            .editorError($error)
            .sheet(isPresented: $editingCaffeine) {
                if let drink = selected {
                    NumberSheet(
                        title: String(localized: "Caffeine per serving"), field: String(localized: "Caffeine (mg)"),
                        note: CatalogDrinks.byID(drink.id).map {
                            String(localized: "Typical value for \(Int(saturating: drink.volumeMilliliters.rounded())) mL: \(AlmanacNumber.compact($0.caffeineMilligrams)) mg.")
                        },
                        entry: .caffeine, reset: String(localized: "Use the typical value"),
                        onSave: { try setCaffeine($0, of: drink) },
                        text: NumberEntry.text(drink.caffeineMilligrams))
                }
            }
            .task { drinks = model.allDrinks() }
        }
    }

    // MARK: - Sections

    /// The service's own warnings, shown rather than swallowed. A possible
    /// double tap in particular should not pass unseen, and re-deriving these
    /// in the UI would let the two drift from the service's thresholds.
    private func savedSection(_ warnings: [DrinkLoggingWarning]) -> some View {
        Section {
            if let drink = selected {
                let amount = NumberEntry.milliliters.value(of: amountText) ?? drink.volumeMilliliters
                figure(drink.displayName, String(localized: "\(Int(saturating: amount.rounded())) mL"))
                    .accessibilityIdentifier("drink-saved-amount")
            }
            ForEach(warnings, id: \.type) { warning in
                AlmanacStatusMark(text: warning.message, tone: .warning)
                // It asks whether the drink was meant, so no has to be possible.
                if warning.type == .possibleDoubleTrack {
                    Button("Delete", role: .destructive) { confirmingDelete = true }
                        .accessibilityIdentifier("drink-delete-duplicate")
                }
            }
        } header: {
            Text("Logged, with notes")
        } footer: {
            Text("The drink is saved. These are things worth knowing, not reasons it was rejected.")
        }
    }

    private var drinkSection: some View {
        Section {
            ForEach(catalogDrinks) { drink in
                drinkRow(drink)
            }
            if !customDrinks.isEmpty {
                ForEach(customDrinks) { drink in
                    drinkRow(drink)
                }
            }
            Button {
                addingDrink = true
            } label: {
                Label("Add your own drink", systemImage: "plus.circle")
            }
        } header: {
            Text("What did you drink?")
        } footer: {
            Text("Catalog figures are typical values for the named product, not measured from a published composition table. Your own drinks are your figures and are labelled as such.")
        }
    }

    private func drinkRow(_ drink: Drink) -> some View {
        Button {
            selected = drink
            // Pre-fill the drink's own serving size, so the common case is one
            // tap to pick and one to log.
            amountText = NumberEntry.text(drink.volumeMilliliters.rounded())
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(drink.displayName)
                    Text(qualifierLabel(drink))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if drink.caloriesKcal > 0 {
                    Text("\(AlmanacNumber.compact(drink.caloriesKcal)) kcal")
                        .font(AlmanacTypography.font(.data).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("drink-row-\(drink.id)")
    }

    private var amountSection: some View {
        Section("How much") {
            HStack(spacing: 10) {
                ForEach([250.0, 500.0, 750.0], id: \.self) { preset in
                    Button("\(Int(preset)) mL") { amountText = NumberEntry.text(preset) }
                        .buttonStyle(.bordered)
                }
            }
            NumberField(String(localized: "Custom amount, in mL"), text: $amountText,
                        entry: .milliliters.starting(at: selected?.volumeMilliliters))
        }
    }

    /// The figures for the amount actually selected, not the drink's catalog
    /// serving — logging half a can must not credit a full can. Nil per field
    /// rather than zero, so an absent figure never reads as "none".
    @ViewBuilder
    private var nutritionSection: some View {
        if let drink = selected, let amount = NumberEntry.milliliters.value(of: amountText) {
            let scale = drink.volumeMilliliters > 0 ? amount / drink.volumeMilliliters : 1
            Section {
                if drink.caloriesKcal > 0 {
                    figure(String(localized: "Calories"), String(localized: "\(AlmanacNumber.compact(drink.caloriesKcal * scale)) kcal"))
                }
                if drink.sodiumMilligrams > 0 {
                    figure(String(localized: "Sodium"), String(localized: "\(AlmanacNumber.compact(drink.sodiumMilligrams * scale)) mg"))
                }
                if let sugar = drink.sugarGrams, sugar > 0 {
                    figure(String(localized: "Sugar"), String(localized: "\(AlmanacNumber.compact(sugar * scale)) g"))
                }
                if drink.caffeineMilligrams > 0 {
                    figure(isOwnCaffeine(drink) ? String(localized: "Caffeine (your figure)") : String(localized: "Caffeine"),
                           String(localized: "\(AlmanacNumber.compact(drink.caffeineMilligrams * scale)) mg"))
                }
                // A catalog drink's caffeine is a typical figure; the person may
                // know theirs (a stronger brew, a double shot). Only caffeine.
                if !drink.isCustom, (CatalogDrinks.byID(drink.id)?.caffeineMilligrams ?? 0) > 0 {
                    Button("Change caffeine") { editingCaffeine = true }
                    .accessibilityIdentifier("drink-change-caffeine")
                }
            } header: {
                Text("This amount")
            } footer: {
                Text(scalingFootnote(drink, scale: scale))
            }
        }
    }

    private func figure(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(AlmanacTypography.font(.body))
            Spacer(minLength: 12)
            Text(value).font(AlmanacTypography.font(.data).monospacedDigit())
        }
    }

    // MARK: - Caffeine preset

    private func isOwnCaffeine(_ drink: Drink) -> Bool {
        guard !drink.isCustom, let typical = CatalogDrinks.byID(drink.id) else { return false }
        return typical.caffeineMilligrams != drink.caffeineMilligrams
    }

    /// Saves the person's figure, or with nil puts the typical one back, then
    /// re-reads the list so the selected drink carries it.
    private func setCaffeine(_ milligrams: Double?, of drink: Drink) throws {
        try model.setCaffeinePreset(drinkID: drink.id, milligrams: milligrams)
        drinks = model.allDrinks()
        selected = drinks.first { $0.id == drink.id }
    }

    // MARK: - Data

    private var catalogDrinks: [Drink] { drinks.filter { !$0.isCustom } }
    private var customDrinks: [Drink] { drinks.filter(\.isCustom) }

    private func qualifierLabel(_ drink: Drink) -> String {
        drink.isCustom ? String(localized: "Your figures") : String(localized: "Typical value, not measured")
    }

    private func scalingFootnote(_ drink: Drink, scale: Double) -> String {
        let base = Int(saturating: drink.volumeMilliliters.rounded())
        if abs(scale - 1) < 0.001 {
            return drink.isCustom
                ? String(localized: "Your own figures for \(base) mL.")
                : String(localized: "Typical values for a \(base) mL serving, not measured from a composition table.")
        }
        return drink.isCustom
            ? String(localized: "Scaled from a \(base) mL serving to the amount logged. Your own figures.")
            : String(localized: "Scaled from a \(base) mL serving to the amount logged. Typical values, not measured.")
    }

    // MARK: - Save

    private func save() {
        // With a note up the drink is already written: a second press on Log
        // must not save it again.
        guard let drink = selected, saved == nil else { return }
        do {
            let amount = try NumberEntry.milliliters.required(amountText, named: String(localized: "Custom amount, in mL"))
            let result = try model.logDrink(drink, volume: Milliliters(amount), note: optionalText(note))
            if result.hasWarnings {
                saved = result
            } else {
                finish()
            }
            // Warnings are the service's call (duplicate tap, high sugar, high
            // sodium). They are shown rather than swallowed; a possible double
            // tap in particular should not pass without being seen.
        } catch {
            self.error = String(describing: error)
        }
    }

    private func deleteSaved() {
        guard let saved else { return }
        do {
            try model.delete(id: saved.hydrationLogID)
            finish()
        } catch {
            self.error = String(describing: error)
        }
    }

    private func finish() {
        onSaved()
        dismiss()
    }
}

/// Add a drink of the user's own, with their own figures. The service tags it
/// `.userEntered` itself, so nothing entered here can be mistaken for a
/// catalog estimate.
struct CustomDrinkView: View {
    @ObservedObject var model: HydrationModel
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var type: LiquidType = .other
    @State private var volumeText = ""
    @State private var caloriesText = ""
    @State private var sodiumText = ""
    @State private var sugarText = ""
    @State private var caffeineText = ""
    @State private var error: String?
    var onSave: (Drink) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section("Drink") {
                    TextField("Name", text: $name)
                    Picker("Kind", selection: $type) {
                        ForEach(LiquidType.allCases, id: \.self) {
                            Text(readable($0.rawValue)).tag($0)
                        }
                    }
                    NumberField(String(localized: "Serving size (mL)"), text: $volumeText, entry: .milliliters,
                                id: "custom-drink-serving")
                }
                Section {
                    NumberField(String(localized: "Calories (kcal)"), text: $caloriesText, entry: Self.calories,
                                id: "custom-drink-calories")
                    NumberField(String(localized: "Sodium (mg)"), text: $sodiumText, entry: Self.sodium,
                                id: "custom-drink-sodium")
                    NumberField(String(localized: "Sugar (g, optional)"), text: $sugarText, entry: Self.sugar,
                                id: "custom-drink-sugar")
                    NumberField(String(localized: "Caffeine (mg, optional)"), text: $caffeineText, entry: .caffeine,
                                id: "custom-drink-caffeine")
                } header: {
                    Text("Nutrition")
                } footer: {
                    Text("These are your figures, taken on your word, and stay labelled as yours. Almanac does not verify them against a composition table.")
                }
            }
            .navigationTitle("New drink")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                }
            }
            .editorError($error)
        }
    }

    private static let calories = NumberEntry(0...5_000, step: 10, start: 0)
    private static let sodium = NumberEntry(0...10_000, step: 10, start: 0)
    private static let sugar = NumberEntry(0...1_000, step: 1, start: 0)

    private func save() {
        do {
            let volume = try NumberEntry.milliliters.required(volumeText, named: String(localized: "Serving size (mL)"))
            // Blank counts as none. A number that cannot be read is refused: it
            // used to be saved as zero.
            let calories = try Self.calories.number(in: caloriesText, named: String(localized: "Calories (kcal)"))
            let sodium = try Self.sodium.number(in: sodiumText, named: String(localized: "Sodium (mg)"))
            let sugar = try Self.sugar.number(in: sugarText, named: String(localized: "Sugar"))
            let caffeine = try NumberEntry.caffeine.number(in: caffeineText, named: String(localized: "Caffeine (mg)"))
            // Persisted through the service, not just constructed here: a drink
            // that is not in `hydration_drink` would vanish on next launch, and
            // the service is what stamps it `.userEntered`.
            let drink = try model.saveCustomDrink(
                name: name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ? "Custom drink" : name,
                liquidType: type, volumeMilliliters: volume,
                caloriesKcal: calories ?? 0,
                sodiumMilligrams: sodium ?? 0,
                sugarGrams: sugar,
                caffeineMilligrams: caffeine ?? 0)
            onSave(drink)
            dismiss()
        } catch {
            self.error = String(describing: error)
        }
    }
}
