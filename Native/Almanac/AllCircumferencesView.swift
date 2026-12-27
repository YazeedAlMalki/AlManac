import AlmanacCore
import SwiftUI

/// Every circumference reading, newest first. The Body circumferences screen
/// shows only the last three.
@MainActor
struct AllCircumferencesView: View {
    let db: Database
    let onChanged: () -> Void

    @State private var entries: [BodyMeasurement] = []
    @State private var editing: BodyMeasurement?
    @State private var pendingDelete: BodyMeasurement?
    @State private var error: String?

    var body: some View {
        List(entries) { entry in
            CircumferenceEntryRow(entry: entry, onEdit: { editing = entry }, onDelete: { pendingDelete = entry })
        }
        .navigationTitle("All entries")
        .task { reload() }
        .sheet(item: $editing) { entry in
            CircumferenceEditor(db: db, entry: entry) { reload(); onChanged() }
        }
        .confirmsCircumferenceDelete($pendingDelete, perform: delete)
        .editorError($error)
    }

    private func reload() {
        do { entries = try BodyMeasurementStore(db: db).recentEntries(limit: .max) }
        catch { self.error = error.localizedDescription }
    }

    private func delete(_ entry: BodyMeasurement) {
        do {
            try BodyMeasurementStore(db: db).delete(id: entry.id)
            reload()
            onChanged()
        } catch { self.error = error.localizedDescription }
    }
}
