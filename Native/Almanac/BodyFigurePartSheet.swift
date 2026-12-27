import AlmanacCore
import SwiftUI

/// One part of the body figure: its size, where that comes from, and a field
/// to log a new reading.
@MainActor
struct BodyFigurePartSheet: View {
    let db: Database
    let part: FigurePart
    let value: FigureValue?
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var side = BodyMeasurementSide.left
    @State private var tracksSides = false
    @State private var confirmUnusual = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                if let value {
                    LabeledContent(value.origin, value: value.sizeText)
                        .accessibilityIdentifier("figure-part-value")
                }
                Section {
                    if tracksSides && part.type.supportsSides {
                        Picker("Side", selection: $side) {
                            Text("Left").tag(BodyMeasurementSide.left)
                            Text("Right").tag(BodyMeasurementSide.right)
                        }
                        .accessibilityIdentifier("figure-part-side")
                    }
                    TextField("Circumference (cm)", text: $text)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("figure-part-field")
                } header: {
                    Text("Log today's measurement")
                } footer: {
                    if part.side != nil && !tracksSides {
                        Text("Left and right are logged together. To log each side, turn on side tracking in Settings.")
                    } else {
                        Text("A second measurement on the same day corrects the first.")
                    }
                }
            }
            .navigationTitle(tracksSides ? part.name : part.type.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .task {
                side = part.side ?? .left
                do { tracksSides = try ProfileStore(db: db).profile().bodyMeasurementTrackSides }
                catch { self.error = error.localizedDescription }
            }
            .alert("That looks unusually low or high", isPresented: $confirmUnusual) {
                Button("Save anyway") { save(allowUnusual: true) }
                Button("Cancel", role: .cancel) {}
            } message: { Text("Check the measurement and that it is in centimeters.") }
            .editorError($error)
        }
    }

    private func save(allowUnusual: Bool = false) {
        guard let cm = FigureInput.number(text) else {
            error = String(localized: "Enter a number in centimeters.")
            return
        }
        do {
            try BodyMeasurementStore(db: db).logFromFigure(
                BodyMeasurementDraft(measuredAt: Date(), measurementType: part.type,
                                     side: tracksSides && part.type.supportsSides ? side : nil, valueCm: cm),
                allowUnusualValue: allowUnusual)
            onSaved()
            dismiss()
        } catch BodyMeasurementError.unusuallySized { confirmUnusual = true }
        catch { self.error = error.localizedDescription }
    }
}

enum FigureInput {
    /// A number as typed, in the person's own digits and decimal mark.
    static func number(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return Double(userInput: trimmed) ?? (try? Double(trimmed, format: .number, lenient: false))
    }
}
