import SwiftUI
import AlmanacCore

/// Settings → About → Data Sources & Licenses (formerly "Attributions").
///
/// The source entries come from `AttributionCatalog`, which is compiled into
/// the app, so the page needs no network. The per-author list is read from the
/// local `exerciseCatalog`, so it is offline too. If a source's entry is
/// missing the build would have failed (`AttributionAudit`), so this view never
/// has to decide what to do about an uncredited source.
struct AttributionsView: View {
    let db: Database?

    @State private var authors: [String: [ExerciseAuthorCredit]] = [:]

    var body: some View {
        List {
            Section {
                Text("Almanac's food, recipe and exercise data come from the sources below. Each is shown with its author, its licence, and whether Almanac changed it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            ForEach(AttributionCatalog.sections, id: \.title) { section in
                Section(section.title) {
                    ForEach(section.entries, id: \.sourceId) { entry in
                        entryView(entry)
                    }
                }
            }

            Section("Calculations") {
                ForEach(AttributionCatalog.methods) { method in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(method.use).font(.headline)
                        Text(method.citation).font(.caption).foregroundStyle(.secondary)
                        if let url = URL(string: method.url) { Link(method.url, destination: url).font(.footnote) }
                    }
                    .padding(.vertical, 2)
                }
            }

            ForEach(AttributionCatalog.entries, id: \.sourceId) { entry in
                if let credits = authors[entry.sourceId], !credits.isEmpty {
                    Section("\(entry.title) — exercise authors") {
                        ForEach(credits) { credit in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(credit.author)
                                if let license = credit.license {
                                    Text(license.name).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Data Sources & Licenses")
        .navigationBarTitleDisplayMode(.inline)
        .task { loadAuthors() }
    }

    @ViewBuilder
    private func entryView(_ entry: Attribution) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.title).font(.headline)
            Text(entry.author).font(.subheadline).foregroundStyle(.secondary)
            if let notice = entry.sourceNotice {
                Text(notice).font(.caption).foregroundStyle(.secondary)
            }
            if let url = URL(string: entry.sourceURL) {
                Link(entry.sourceURL, destination: url).font(.footnote)
            }
            ForEach(entry.licenses, id: \.url) { license in
                if let url = URL(string: license.url) {
                    Link(license.name, destination: url).font(.footnote)
                }
            }
            if entry.isModified, let note = entry.modificationNote {
                Text("Modified: \(note)").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    /// One row per distinct (author, licence) pair in the local catalog — an
    /// exercise source names an author per row, and listing them here satisfies
    /// the per-exercise attribution obligation without a per-row detail screen.
    /// The grouping itself lives in `ExerciseAuthorCredits` (core, tested).
    /// Authors come from the catalogue rows and from every source merged into
    /// a record (`exerciseSource`), so a wger author whose exercise was merged
    /// into another source's record is still listed.
    private func loadAuthors() {
        let store = db.map { ExerciseCatalogStore(db: $0) }
        guard let entries = try? store?.all(), let sources = try? store?.sources() else { return }
        var pairs: [String: [(author: String?, licenseGroup: String)]] = [:]
        for entry in entries { pairs[entry.sourceId, default: []].append((author: entry.licenseAuthor, licenseGroup: entry.licenseGroup)) }
        for source in sources { pairs[source.sourceId, default: []].append((author: source.licenseAuthor, licenseGroup: source.licenseGroup)) }
        authors = pairs.mapValues { ExerciseAuthorCredits.distinct($0) }
    }
}
