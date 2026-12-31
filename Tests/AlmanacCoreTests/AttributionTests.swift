import Testing
import Foundation
@testable import AlmanacCore

/// The Attributions page is content bundled in the app, and this suite is the
/// build gate that keeps it honest: every source the app actually bundles must
/// have an entry, and each entry must carry the four things a CC BY-SA
/// obligation needs — title, author, source link, licence + link. Mirrors
/// `ProvenanceTests`' `BundleGuard` pattern: a missing entry is a test
/// failure, and therefore a build failure, not a discovery made after ship.
@Suite("Attribution catalog + build guard")
struct AttributionTests {

    @Test("Every bundled source passes the attribution build guard")
    func bundledSourcesAreAttributed() throws {
        // Reads the real registry and the real bundled-source list, so this
        // test is the guard rather than a restatement of it.
        try AttributionAudit.assertAttributed(AttributionCatalog.bundledSourceIds)
    }

    @Test("Every shipped nutrition source has its publisher and licence details")
    func nutritionSourcesAreCredited() {
        let expected: [String: (title: String, author: String, notice: String, url: String,
                                licenses: [String: String], modified: Bool)] = [
            "usda": ("USDA FoodData Central: Foundation Foods, SR Legacy and FNDDS",
                     "U.S. Department of Agriculture, Agricultural Research Service",
                     "U.S. Department of Agriculture, Agricultural Research Service. FoodData Central, 2019. fdc.nal.usda.gov.",
                     "https://fdc.nal.usda.gov/",
                     ["CC0 1.0 Universal": "https://creativecommons.org/publicdomain/zero/1.0/"], false),
            "ciqual": ("ANSES-CIQUAL French food composition table 2025", "ANSES",
                       "ANSES. Table de composition nutritionnelle des aliments Ciqual 2025. Licensed under CC BY 4.0.",
                       "https://doi.org/10.5281/zenodo.17550133",
                       ["CC BY 4.0": "https://creativecommons.org/licenses/by/4.0/",
                        "Etalab Open Licence 2.0": "https://www.etalab.gouv.fr/licence-ouverte-open-licence"], true),
            "cofid": ("McCance and Widdowson's Composition of Foods Integrated Dataset 2021",
                      "Public Health England",
                      "Contains public sector information licensed under the Open Government Licence v3.0. Source: McCance and Widdowson's The Composition of Foods Integrated Dataset 2021, Public Health England.",
                      "https://www.gov.uk/government/publications/composition-of-foods-integrated-dataset-cofid",
                      ["Open Government Licence v3.0": "https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/"], true)
        ]

        #expect(Set(expected.keys).isSubset(of: Set(AttributionCatalog.bundledSourceIds)))
        for (id, details) in expected {
            let entry = AttributionCatalog.entry(for: id)
            #expect(entry?.title == details.title, "\(id) title")
            #expect(entry?.author == details.author, "\(id) author")
            #expect(entry?.sourceNotice == details.notice, "\(id) source notice")
            #expect(entry?.sourceURL == details.url, "\(id) source URL")
            #expect(Set(entry?.licenses.map(\.name) ?? []) == Set(details.licenses.keys), "\(id) licences")
            #expect(Dictionary(uniqueKeysWithValues: entry?.licenses.map { ($0.name, $0.url) } ?? [])
                    == details.licenses, "\(id) licence links")
            #expect(entry?.isModified == details.modified, "\(id) modification status")
            if details.modified {
                let note = entry?.modificationNote ?? ""
                #expect(note.isEmpty == false, "\(id) change note")
            }
        }
    }

    /// The pictures carry a licence record each; the page credits their sources.
    /// The two must agree, and every shipped picture has been changed at least by
    /// compressing it, which CC BY-SA asks us to say.
    @Test("Every exercise picture's source is credited, with its author, licence and changes")
    func exercisePicturesAreCredited() throws {
        let bySource = Dictionary(grouping: ExercisePictures.all, by: \.source)
        #expect(Set(bySource.keys) == ["workout-guide", "everkinetic", "open-exercise-art"])
        for (source, pictures) in bySource {
            #expect(AttributionCatalog.bundledSourceIds.contains(source))
            let entry = try #require(AttributionCatalog.entry(for: source), "\(source)")
            #expect(Set(pictures.map(\.author)) == [entry.author], "\(source)")
            #expect(Set(pictures.map(\.license)).isSubset(of: Set(entry.licenses.map(\.name))), "\(source)")
            #expect(entry.isModified && entry.modificationNote?.isEmpty == false, "\(source)")
        }
        let shown = AttributionCatalog.sections.first { $0.title == "Exercises" }?.entries.map(\.sourceId) ?? []
        #expect(Set(bySource.keys).isSubset(of: shown))
        #expect(!AttributionCatalog.entries.contains { ($0.modificationNote ?? "").contains("unmodified") })
        #expect(AttributionCatalog.entry(for: "free-exercise-db")?.title == "Free Exercise DB exercise data")
    }

    /// The body figure's shapes are adapted from MakeHuman's CC0 files, and its
    /// guesses for parts not measured were fitted to ANSUR II. The survey itself
    /// is not in the app, so its entry says so instead of naming a licence.
    @Test("The body figure's shapes and estimates credit MakeHuman and ANSUR II")
    func bodyFigureIsCredited() throws {
        #expect(Set(["makehuman", "ansur-ii"]).isSubset(of: AttributionCatalog.bundledSourceIds))
        let shapes = try #require(AttributionCatalog.entry(for: "makehuman"))
        #expect(shapes.licenses == [AttributionCatalog.cc0])
        #expect(shapes.isModified)
        let survey = try #require(AttributionCatalog.entry(for: "ansur-ii"))
        #expect(survey.licenses.map(\.name) == ["Cleared for unlimited public release; no survey data in the app"])
        #expect(try #require(survey.modificationNote).contains("soldiers"))
    }

    /// The digestion screens use the seven-type scale of Lewis & Heaton (1997),
    /// so the scale is a bundled source and needs an entry like any dataset. The
    /// type names and summaries are Almanac's own words (audit P0-1, 2026-10-22);
    /// the entry credits the paper's origin of the scale and says that nothing is
    /// reproduced, rather than naming a licence nobody granted.
    @Test("The Bristol Stool Form Scale is a bundled source, credited to its paper")
    func bristolScaleIsCredited() throws {
        #expect(AttributionCatalog.bundledSourceIds.contains("bristol-stool-form-scale"))
        let entry = try #require(AttributionCatalog.entry(for: "bristol-stool-form-scale"))
        #expect(entry.title == "Bristol Stool Form Scale")
        #expect(entry.author == "S. J. Lewis and K. W. Heaton, University of Bristol")
        #expect(entry.sourceURL == "https://doi.org/10.3109/00365529709011203")
        #expect(entry.sourceNotice == "Lewis SJ, Heaton KW. Stool form scale as a useful guide to intestinal "
                + "transit time. Scandinavian Journal of Gastroenterology. 1997;32(9):920–924.")
        #expect(entry.licenses.map(\.name) == ["Credited as the origin of the scale; no text or images reproduced"],
                "the entry must not borrow an open licence the paper never granted")
        #expect(entry.isModified, "the in-app names and summaries are Almanac's own wording")
        try AttributionAudit.assertAttributed(["bristol-stool-form-scale"])
    }

    @Test("A bundled source with no entry fails the build")
    func missingEntryFailsTheBuild() {
        #expect(throws: MissingAttribution.self) {
            try AttributionAudit.assertAttributed(["not-a-bundled-source"])
        }
    }

    @Test("Every entry carries title, author, source link and at least one licence link")
    func entriesAreComplete() {
        #expect(!AttributionCatalog.entries.isEmpty)
        for entry in AttributionCatalog.entries {
            #expect(!entry.title.isEmpty, "\(entry.sourceId) needs a title")
            #expect(!entry.author.isEmpty, "\(entry.sourceId) needs an author")
            #expect(!entry.sourceURL.isEmpty, "\(entry.sourceId) needs a source link")
            #expect(!entry.licenses.isEmpty, "\(entry.sourceId) needs at least one licence")
            for license in entry.licenses {
                #expect(!license.name.isEmpty, "\(entry.sourceId) has an unnamed licence")
                #expect(license.url.hasPrefix("https://"), "\(entry.sourceId) licence link must be a URL")
            }
        }
    }

    @Test("Every bundled source id resolves to an entry")
    func bundledIdsResolve() {
        for id in AttributionCatalog.bundledSourceIds {
            #expect(AttributionCatalog.entry(for: id) != nil, "\(id) is bundled but has no entry")
        }
    }

    @Test("An entry marked modified without a description fails the build")
    func modifiedWithoutNoteFailsTheBuild() {
        let bad = Attribution(sourceId: "x", title: "X", author: "A", sourceURL: "https://example.org",
                              licenses: [AttributionCatalog.cc0], isModified: true, modificationNote: nil)
        #expect(throws: IncompleteAttribution.self) {
            try AttributionAudit.assertAttributed(["x"], entries: [bad])
        }
    }

    @Test("A modified entry that describes the change passes")
    func modifiedWithNotePasses() throws {
        let good = Attribution(sourceId: "x", title: "X", author: "A", sourceURL: "https://example.org",
                               licenses: [AttributionCatalog.cc0], isModified: true,
                               modificationNote: "Recoloured at render time; no pixels changed.")
        try AttributionAudit.assertAttributed(["x"], entries: [good])
    }

    @Test("Stored exercise licence-group codes map to a licence and link")
    func licenceGroupCodesMap() {
        #expect(AttributionCatalog.licenseReference(forGroup: "cc0")?.name == "CC0 1.0")
        #expect(AttributionCatalog.licenseReference(forGroup: "cc_by_sa_3")?.name == "CC BY-SA 3.0")
        #expect(AttributionCatalog.licenseReference(forGroup: "cc_by_sa_4")?.url
                == "https://creativecommons.org/licenses/by-sa/4.0/")
        #expect(AttributionCatalog.licenseReference(forGroup: "not_a_licence") == nil)
    }

    @Test("Every credit appears on the Data Sources & Licenses page exactly once, in a headed group")
    func everyEntryIsInExactlyOneSection() {
        let shown = AttributionCatalog.sections.flatMap { $0.entries.map(\.sourceId) }
        #expect(shown.sorted() == AttributionCatalog.entries.map(\.sourceId).sorted())
        #expect(Set(shown).count == shown.count)
        #expect(AttributionCatalog.sections.map(\.title) == [
            "Nutrition data", "Packaged products", "Recipes", "Exercises", "Other"])
        #expect(AttributionCatalog.sections.first?.entries.map(\.sourceId) == ["usda", "ciqual", "cofid"])
    }

    @Test("AFCD is share-alike, so it can never be a bundled source (docs/adr/0002)")
    func afcdIsNotShippable() {
        #expect(SourceIdentifier.Namespace.afcd.licenceGroup == .shareAlike)
        #expect(SourceIdentifier.Namespace.afcd.licenceGroup.isShippable == false)
        #expect(AttributionCatalog.bundledSourceIds.contains("afcd") == false)
    }

    @Test("A food names its source as the Attributions page does, and Almanac's own as Almanac")
    func foodSourceNameMatchesItsCredit() {
        func food(_ namespace: SourceIdentifier.Namespace) -> NutritionFood {
            NutritionFood(ref: SourceIdentifier(namespace: namespace, localID: "1"),
                          licenceGroup: namespace.licenceGroup, foodGroupCode: "", foodGroupName: "",
                          sourceRecord: "", names: [:], primaryName: "")
        }
        for namespace: SourceIdentifier.Namespace in [.usda, .ciqual, .cofid] {
            #expect(food(namespace).sourceName == AttributionCatalog.entry(for: namespace.rawValue)?.title)
        }
        #expect(food(.ciqual).sourceName == "ANSES-CIQUAL French food composition table 2025")
        #expect(food(.almanac).sourceName == "Almanac")
    }
}
