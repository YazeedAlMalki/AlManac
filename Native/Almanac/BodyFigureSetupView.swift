import AlmanacCore
import SwiftUI

/// Asked once, before the first figure: what is missing, the body type, and
/// every measurement, which can all be skipped.
@MainActor
struct BodyFigureSetupView: View {
    let db: Database
    let onDone: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var needs: [BodyFigureStore.Need] = []
    @State private var parts: [FigurePart] = []
    @State private var shape: BiologicalSex?
    @State private var height = ""
    @State private var weight = ""
    @State private var bodyType: BodyType?
    @State private var sizes: [FigurePart: String] = [:]
    @State private var confirmUnusual = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("This figure is an estimate, not an accurate picture of your body.")
                }
                if needs.contains(.shape) {
                    Section {
                        Picker("Figure shape", selection: $shape) {
                            Text("Choose").tag(BiologicalSex?.none)
                            Text("Male").tag(BiologicalSex?.some(.male))
                            Text("Female").tag(BiologicalSex?.some(.female))
                        }
                        .accessibilityIdentifier("figure-setup-shape")
                    } header: {
                        Text("Which figure shape should we use?")
                    } footer: {
                        Text("Only for this figure. Your profile stays as it is.")
                    }
                }
                if needs.contains(.height) || needs.contains(.weight) {
                    Section("About you") {
                        if needs.contains(.height) {
                            NumberField(String(localized: "Height (cm)"), text: $height, entry: Self.height,
                                        id: "figure-setup-height")
                        }
                        if needs.contains(.weight) {
                            NumberField(String(localized: "Weight (kg)"), text: $weight, entry: .weight,
                                        id: "figure-setup-weight")
                        }
                    }
                }
                if needs.contains(.bodyType) {
                    Section {
                        Picker("Body type", selection: $bodyType) {
                            Text("Choose").tag(BodyType?.none)
                            ForEach(BodyType.allCases, id: \.self) { Text($0.title).tag(BodyType?.some($0)) }
                        }
                        .accessibilityIdentifier("figure-setup-type")
                    } footer: {
                        Text("Shapes only the parts you don't measure. You can change it at any time.")
                    }
                }
                if !parts.isEmpty {
                    Section {
                        ForEach(parts, id: \.self) { part in
                            NumberField(part.name,
                                        text: Binding(get: { sizes[part] ?? "" }, set: { sizes[part] = $0 }),
                                        entry: part.type.entry, limits: .usual,
                                        id: "figure-setup-\(part.type.rawValue)\(part.side.map { "-" + $0.rawValue } ?? "")")
                        }
                    } header: {
                        Text("Your measurements (cm)")
                    } footer: {
                        Text("Skip any you like. Skipped parts are estimated and drawn in a lighter grey.")
                    }
                }
            }
            .navigationTitle("Set up body figure")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { save() } }
            }
            .task { load() }
            .alert("Some measurements look unusually low or high", isPresented: $confirmUnusual) {
                Button("Save anyway") { save(allowUnusual: true) }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Check the measurement and that it is in centimeters.") }
            .editorError($error)
        }
    }

    private func load() {
        do {
            needs = try BodyFigureStore(db: db).needs()
            // Only the points never measured: the rest are on the figure.
            let measured = Set(try BodyMeasurementStore(db: db).recentEntries(limit: .max).map(\.measurementType))
            parts = FigurePart.all(showSides: try ProfileStore(db: db).profile().bodyMeasurementTrackSides)
                .filter { !measured.contains($0.type) }
        } catch { self.error = error.localizedDescription }
    }

    /// The heights the figure can be drawn at.
    private static let height = NumberEntry(100...230, step: 1, start: 170)

    /// Everything is checked before anything is saved, and saved together.
    private func save(allowUnusual: Bool = false) {
        if needs.contains(.shape), shape == nil {
            error = String(localized: "Choose which figure shape to use.")
            return
        }
        let heightCm = Self.height.value(of: height), weightKg = NumberEntry.weight.value(of: weight)
        if needs.contains(.height), heightCm == nil {
            error = String(localized: "Enter your height in centimeters, from 100 to 230.")
            return
        }
        if needs.contains(.weight), weightKg == nil {
            error = String(localized: "Enter your weight in kilograms, from 25 to 350.")
            return
        }
        if needs.contains(.bodyType), bodyType == nil {
            error = String(localized: "Choose the body type closest to yours.")
            return
        }
        var readings: [BodyFigureStore.SetupAnswers.Reading] = []
        for part in parts {
            let text = (sizes[part] ?? "").trimmingCharacters(in: .whitespaces)
            if text.isEmpty { continue }
            guard let cm = NumberEntry.parse(text), cm > 0 else {
                error = String(localized: "Check \(part.name): enter a number in centimeters, or leave it empty.")
                return
            }
            readings.append(.init(part: part, cm: cm))
        }
        if !allowUnusual, readings.contains(where: { !$0.part.type.plausibleRange.contains($0.cm) }) {
            confirmUnusual = true
            return
        }

        do {
            try BodyFigureStore(db: db).completeSetup(
                .init(shape: needs.contains(.shape) ? shape : nil,
                      heightCm: needs.contains(.height) ? heightCm : nil,
                      weightKg: needs.contains(.weight) ? weightKg : nil,
                      bodyType: needs.contains(.bodyType) ? bodyType : nil,
                      readings: readings),
                at: Date())
            onDone()
            dismiss()
        } catch { self.error = error.localizedDescription }
    }
}
