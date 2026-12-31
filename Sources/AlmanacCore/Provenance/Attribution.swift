import Foundation

/// One licence a source ships under, with the link the Attributions page
/// shows. A source can carry more than one licence (wger licenses each
/// exercise separately), so an `Attribution` holds a list of these rather
/// than a single name/URL pair.
public struct LicenseReference: Sendable, Hashable {
    public let name: String
    public let url: String

    public init(name: String, url: String) {
        self.name = name
        self.url = url
    }
}

/// A credits entry for one third-party source, in the shape the CC BY-SA
/// obligation needs: title, author, source link, licence(s) + link, and —
/// when Almanac changed the files — a statement of what changed.
public struct Attribution: Sendable, Hashable {
    public let sourceId: String
    public let title: String
    public let author: String
    public let sourceNotice: String?
    public let sourceURL: String
    public let licenses: [LicenseReference]
    public let isModified: Bool
    public let modificationNote: String?

    public init(sourceId: String, title: String, author: String, sourceURL: String,
                licenses: [LicenseReference], isModified: Bool = false, modificationNote: String? = nil,
                sourceNotice: String? = nil) {
        self.sourceId = sourceId
        self.title = title
        self.author = author
        self.sourceNotice = sourceNotice
        self.sourceURL = sourceURL
        self.licenses = licenses
        self.isModified = isModified
        self.modificationNote = modificationNote
    }
}

/// One headed group on the Data Sources & Licenses page.
public struct AttributionSection: Sendable, Hashable {
    public let title: String
    public let entries: [Attribution]
}

extension AttributionCatalog {
    /// The page's groups, in display order. The ids are listed by hand so the order is a decision;
    /// an entry no group names still shows, under "Other", so a credit can never drop off the page.
    private static let sectionPlan: [(title: String, ids: [String])] = [
        ("Nutrition data", ["usda", "ciqual", "cofid"]),
        ("Packaged products", ["off"]),
        ("Recipes", ["wikibooks-cookbook"]),
        ("Exercises", ["workout-guide", "everkinetic", "open-exercise-art", "free-exercise-db", "wger"]),
    ]

    public static var sections: [AttributionSection] {
        let named = Set(sectionPlan.flatMap(\.ids))
        var result = sectionPlan.map { plan in
            AttributionSection(title: plan.title, entries: plan.ids.compactMap(entry(for:)))
        }
        let other = entries.filter { !named.contains($0.sourceId) }
        if !other.isEmpty { result.append(AttributionSection(title: "Other", entries: other)) }
        return result.filter { !$0.entries.isEmpty }
    }
}

/// A published method a calculation follows. Only its numbers are used, nothing is
/// copied from it, so there is a reference to give and no licence.
public struct MethodReference: Sendable, Hashable, Identifiable {
    public let id: String
    public let use: String
    public let citation: String
    public let url: String
}

extension AttributionCatalog {
    public static var methods: [MethodReference] {
        [
            MethodReference(
                id: "keytel-2005", use: localized("Workout calories from heart rate"),
                citation: "Keytel LR, Goedecke JH, Noakes TD, et al. Prediction of energy expenditure from heart rate monitoring during submaximal exercise. J Sports Sci. 2005;23(3):289–97.",
                url: "https://doi.org/10.1080/02640410470001730089"),
            MethodReference(
                id: "who-gpaq", use: localized("Workout calories from weight, time and effort"),
                citation: "World Health Organization. Global Physical Activity Questionnaire (GPAQ) Analysis Guide.",
                url: "https://www.who.int/docs/default-source/ncds/ncd-surveillance/gpaq-analysis-guide.pdf"),
            MethodReference(
                id: "cdc-intensity", use: localized("What counts as moderate or vigorous effort"),
                citation: "Centers for Disease Control and Prevention. How to Measure Physical Activity Intensity.",
                url: "https://www.cdc.gov/physical-activity-basics/measuring/index.html"),
        ]
    }
}

public struct MissingAttribution: Error, CustomStringConvertible, Sendable {
    public let sourceId: String
    public init(sourceId: String) { self.sourceId = sourceId }
    public var description: String {
        "BUILD FAILURE: bundled source '\(sourceId)' has no entry on the Attributions page."
    }
}

public struct IncompleteAttribution: Error, CustomStringConvertible, Sendable {
    public let sourceId: String
    public let reason: String
    public init(sourceId: String, reason: String) {
        self.sourceId = sourceId
        self.reason = reason
    }
    public var description: String {
        "BUILD FAILURE: the attribution entry for '\(sourceId)' \(reason)."
    }
}

/// The Attributions page's content, bundled in the app so it works offline.
///
/// `bundledSourceIds` is the set of sources the build actually ships — it is
/// deliberately separate from `entries` so that a source can be vetted and
/// documented here without being claimed as shipped.
public enum AttributionCatalog {
    public static let cc0 = LicenseReference(name: "CC0 1.0",
        url: "https://creativecommons.org/publicdomain/zero/1.0/")
    public static let ccBySa30 = LicenseReference(name: "CC BY-SA 3.0",
        url: "https://creativecommons.org/licenses/by-sa/3.0/")
    public static let ccBySa40 = LicenseReference(name: "CC BY-SA 4.0",
        url: "https://creativecommons.org/licenses/by-sa/4.0/")
    public static let cc0Universal = LicenseReference(name: "CC0 1.0 Universal",
        url: "https://creativecommons.org/publicdomain/zero/1.0/")
    public static let ccBy40 = LicenseReference(name: "CC BY 4.0",
        url: "https://creativecommons.org/licenses/by/4.0/")
    public static let etalabOpen2 = LicenseReference(name: "Etalab Open Licence 2.0",
        url: "https://www.etalab.gouv.fr/licence-ouverte-open-licence")
    public static let openGovernment3 = LicenseReference(name: "Open Government Licence v3.0",
        url: "https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/")
    public static let unlicense = LicenseReference(name: "Unlicense",
        url: "https://unlicense.org/")
    public static let mit = LicenseReference(name: "MIT",
        url: "https://opensource.org/license/mit")
    public static let odbl = LicenseReference(name: "Open Database License (ODbL) 1.0",
        url: "https://opendatacommons.org/licenses/odbl/1-0/")
    public static let dbcl = LicenseReference(name: "Database Contents License (DbCL) 1.0",
        url: "https://opendatacommons.org/licenses/dbcl/1-0/")
    public static let loincLicense = LicenseReference(name: "LOINC License",
        url: "https://loinc.org/license")
    /// For a source credited without a licence anyone has identified. Its link
    /// is the work itself, because there is no licence page to link to. Used
    /// rather than borrowing an open licence the source never granted; the
    /// open question is logged in `CONTEXT.md`.
    public static func licenceNotIdentified(workURL: String) -> LicenseReference {
        LicenseReference(name: "No licence identified", url: workURL)
    }

    /// Sources the build ships. Append-only; adding an id here without a
    /// matching `entries` row fails `AttributionAudit`.
    public static let bundledSourceIds: [String] = [
        "workout-guide", "everkinetic", "open-exercise-art", "free-exercise-db", "wger", "usda", "ciqual", "cofid",
        "bristol-stool-form-scale", "loinc", "wikibooks-cookbook", "off",
        "makehuman", "ansur-ii"
    ]

    public static let entries: [Attribution] = [
        Attribution(
            sourceId: "workout-guide",
            title: "workout-guide exercise illustrations and exercise list",
            author: "Bryl Lim",
            sourceURL: "https://github.com/bryllim/workout-guide",
            licenses: [ccBySa40],
            isModified: true,
            modificationNote: "The 302 illustrations are compressed to 16 levels of transparency. "
                + "The compressed files are released under CC BY-SA 4.0."
        ),
        Attribution(
            sourceId: "everkinetic",
            title: "Everkinetic exercise illustrations",
            author: "Greg Priday (Everkinetic)",
            sourceURL: "https://github.com/everkinetic/data",
            licenses: [ccBySa40],
            // Two uses: drawings taken straight from Everkinetic, and
            // workout-guide's frames derived from its art. CC BY-SA requires both
            // changes to be stated; the frames' upstream change is also carried
            // per frame in workout-guide's bundled manifest.
            isModified: true,
            modificationNote: "Illustrations taken from here are scaled to fit 512 × 512 pixels, their "
                + "white background removed, their lines recoloured from black to white, and compressed. "
                + "76 of workout-guide's 302 illustrations are also derived from these: "
                + "rasterized on a transparent 512 × 512 canvas, recoloured for monochrome "
                + "display, and vector-traced by workout-guide, then compressed for this app. "
                + "All the changed files are released under CC BY-SA 4.0."
        ),
        Attribution(
            sourceId: "open-exercise-art",
            title: "Open Exercise Art illustrations",
            author: "Alex Mollard (Open Exercise Art)",
            sourceURL: "https://github.com/AlexMollard/Open-Exercise-Art",
            licenses: [ccBySa40],
            isModified: true,
            modificationNote: "Illustrations are scaled to fit 512 × 512 pixels and compressed to 16 levels "
                + "of transparency. The changed files are released under CC BY-SA 4.0.",
            sourceNotice: "The illustrations were made with AI and reviewed by their author."
        ),
        // The exercise library's two further sources (owner, 2026-10-19;
        // `ExerciseLibrarySeed`). Data only: free-exercise-db's photos left the
        // app on 2026-12-31, because their first publisher has said since August
        // 2020 that they were taken from the internet (`docs/exercise-sources.md`).
        Attribution(
            sourceId: "free-exercise-db",
            title: "Free Exercise DB exercise data",
            author: "yuhonas (free-exercise-db), from wrkout/exercises.json",
            sourceURL: "https://github.com/yuhonas/free-exercise-db",
            licenses: [unlicense],
            isModified: true,
            modificationNote: "Exercise names, muscles and equipment only; no photos or instructions. "
                + "Exercises that are the same as another source's are merged into one record."
        ),
        // wger licenses each exercise separately; the authors are listed per
        // licence below the sources (`ExerciseAuthorCredits`). Only wger's
        // exercise data is used, not its AGPL application code or its images.
        Attribution(
            sourceId: "wger",
            title: "wger Workout Manager exercise data",
            author: "wger project contributors",
            sourceURL: "https://github.com/wger-project/wger",
            licenses: [ccBySa30, ccBySa40, ccBy40, cc0],
            isModified: true,
            modificationNote: "Exercise names, muscles and equipment are matched against the other "
                + "exercise sources and kept, tagged with wger, on the merged record. Exercises with "
                + "no illustration from another source are not included."
        ),
        Attribution(
            sourceId: "usda",
            title: "USDA FoodData Central: Foundation Foods, SR Legacy and FNDDS",
            author: "U.S. Department of Agriculture, Agricultural Research Service",
            sourceURL: "https://fdc.nal.usda.gov/",
            licenses: [cc0Universal],
            sourceNotice: "U.S. Department of Agriculture, Agricultural Research Service. FoodData Central, 2019. fdc.nal.usda.gov."
        ),
        // Packaged products (owner, 2026-10-19; `OpenFoodFactsBundle`). The
        // id is the `off:` namespace so a product's source name resolves like
        // any food's. ODbL 4.3 asks for this notice; 4.4 and 4.6 are met by
        // releasing the adapted database itself under the ODbL (the bundled
        // `open-food-facts.sqlite`) with the method that made it
        // (`tools/openfoodfacts`). Product photos are not used.
        Attribution(
            sourceId: "off",
            title: "Open Food Facts products",
            author: "Open Food Facts contributors",
            sourceURL: "https://world.openfoodfacts.org",
            licenses: [odbl, dbcl],
            isModified: true,
            modificationNote: "Only products sold in the Gulf states with a name and energy, protein, "
                + "fat and carbohydrate are included; energy given only in kJ is converted to kcal; "
                + "barcodes and entries for the same product are merged into one record. This adapted "
                + "database is released under the ODbL 1.0: it is the file open-food-facts.sqlite inside "
                + "the app.",
            sourceNotice: "Contains information from Open Food Facts (https://openfoodfacts.org), which is "
                + "made available here under the Open Database License (ODbL) 1.0. Individual contents "
                + "are under the Database Contents License (DbCL) 1.0."
        ),
        Attribution(
            sourceId: "ciqual",
            title: "ANSES-CIQUAL French food composition table 2025",
            author: "ANSES",
            sourceURL: "https://doi.org/10.5281/zenodo.17550133",
            licenses: [ccBy40, etalabOpen2],
            isModified: true,
            modificationNote: "Converted from ANSES's release XML into Almanac's normalized nutrition "
                + "schema; only mapped foods, nutrients and portions are retained. Published nutrient "
                + "values are preserved.",
            sourceNotice: "ANSES. Table de composition nutritionnelle des aliments Ciqual 2025. Licensed under CC BY 4.0."
        ),
        Attribution(
            sourceId: "cofid",
            title: "McCance and Widdowson's Composition of Foods Integrated Dataset 2021",
            author: "Public Health England",
            sourceURL: "https://www.gov.uk/government/publications/composition-of-foods-integrated-dataset-cofid",
            licenses: [openGovernment3],
            isModified: true,
            modificationNote: "Converted from the integrated dataset into Almanac's normalized nutrition "
                + "schema; only mapped foods, nutrients and portions are retained. Published nutrient "
                + "values are preserved.",
            sourceNotice: "Contains public sector information licensed under the Open Government Licence v3.0. "
                + "Source: McCance and Widdowson's The Composition of Foods Integrated Dataset 2021, Public Health England."
        ),
        // The digestion screens use the seven-type scale of Lewis & Heaton. Since
        // 2026-10-22 (audit P0-1) the type names and summaries are Almanac's own
        // words and no text or image from the paper is reproduced, so the entry
        // credits the scale's origin and says so, instead of naming a licence
        // nobody granted. It stays a bundled source so the credit cannot be
        // dropped by accident.
        Attribution(
            sourceId: "bristol-stool-form-scale",
            title: "Bristol Stool Form Scale",
            author: "S. J. Lewis and K. W. Heaton, University of Bristol",
            sourceURL: "https://doi.org/10.3109/00365529709011203",
            licenses: [LicenseReference(name: "Credited as the origin of the scale; no text or images reproduced",
                                        url: "https://doi.org/10.3109/00365529709011203")],
            isModified: true,
            modificationNote: "Almanac describes the seven types in its own words. The numbering and order "
                + "are the scale's; the names and one-line summaries are not copied from the paper.",
            sourceNotice: "Lewis SJ, Heaton KW. Stool form scale as a useful guide to intestinal "
                + "transit time. Scandinavian Journal of Gastroenterology. 1997;32(9):920–924."
        ),
        // The LOINC codes the lab catalog matches on (`LabLOINCSeed`). The owner
        // accepted the LOINC licence on 2026-10-16 (G5). The notice is the one
        // the licence requires of a product that incorporates LOINC content,
        // verbatim from https://loinc.org/kb/license/.
        Attribution(
            sourceId: "loinc",
            title: "LOINC codes and names for laboratory tests",
            author: "Regenstrief Institute, Inc. and the LOINC Committee",
            sourceURL: "https://loinc.org",
            licenses: [loincLicense],
            sourceNotice: "This material contains content from LOINC (http://loinc.org). LOINC is "
                + "copyright © Regenstrief Institute, Inc. and the Logical Observation Identifiers "
                + "Names and Codes (LOINC) Committee and is available at no cost under the license at "
                + "http://loinc.org/license. LOINC® is a registered United States trademark of "
                + "Regenstrief Institute, Inc."
        ),
        // Kitchen's recipes (`WikibooksRecipeBundle`), chosen by the owner on
        // 2026-10-16 (T04). CC BY-SA 4.0: each recipe also carries its own
        // page title and link (`kitchen_recipe_source`), and the adapted
        // recipes, `Kitchen/Resources/wikibooks-recipes.json`, are released
        // under the same licence.
        Attribution(
            sourceId: "wikibooks-cookbook",
            title: "Wikibooks Cookbook recipes",
            author: "Wikibooks contributors (each recipe's page history lists its authors)",
            sourceURL: "https://en.wikibooks.org/wiki/Cookbook:Table_of_Contents",
            licenses: [ccBySa40],
            isModified: true,
            modificationNote: "Ingredient amounts converted to grams, using USDA FoodData Central "
                + "household weights for cups, spoons and counts, and each ingredient matched to a "
                + "food in Almanac's nutrition data. Seasonings with no stated amount, and pinches "
                + "and dashes, are left out. Methods are not included; each recipe links to its "
                + "page. Recipes that could not be converted in full, or that use pork or alcohol, "
                + "are not included. The adapted recipes are released under CC BY-SA 4.0."
        ),
        // The body figure's two starting shapes (`BodyFigure/Resources`). Only
        // MakeHuman's CC0 assets are used, none of its AGPL program code.
        Attribution(
            sourceId: "makehuman",
            title: "MakeHuman body shapes",
            author: "The MakeHuman team",
            sourceURL: "https://github.com/makehumancommunity/makehuman",
            licenses: [cc0],
            isModified: true,
            modificationNote: "Male and female bodies cut at the neck, posed and smoothed, then reshaped "
                + "in the app to match measurements."
        ),
        // Only numbers fitted to the survey ship (`FigureEstimator`). The
        // publisher names no licence, so the entry quotes its release terms.
        Attribution(
            sourceId: "ansur-ii",
            title: "ANSUR II body measurement survey (2012)",
            author: "U.S. Army Natick Soldier Research, Development and Engineering Center",
            sourceURL: "https://www.openlab.psu.edu/ansur2/",
            licenses: [LicenseReference(name: "Cleared for unlimited public release; no survey data in the app",
                                        url: "https://www.openlab.psu.edu/ansur2/")],
            isModified: true,
            modificationNote: "The body figure's estimates for parts not measured come from formulas fitted "
                + "to this survey. It measured U.S. soldiers, so the estimates fit other people less well."
        )
    ]

    public static func entry(for sourceId: String) -> Attribution? {
        entries.first { $0.sourceId == sourceId }
    }

    /// Maps the `exerciseCatalog.licenseGroup` codes the importer stores onto
    /// the licence name + link a per-exercise credit line shows.
    public static func licenseReference(forGroup group: String) -> LicenseReference? {
        switch group {
        case "cc0": return cc0
        case "cc_by_sa_3": return ccBySa30
        case "cc_by_sa_4": return ccBySa40
        case "cc_by_4": return ccBy40
        case "unlicense": return unlicense
        case "mit": return mit
        default: return nil
        }
    }
}

/// The build guard the acceptance criteria call for: shipping a source with
/// no Attributions entry, or an incomplete entry, fails the build rather than
/// reaching users. Mirrors `BundleGuard.assertShippable`.
public enum AttributionAudit {
    public static func assertAttributed<S: Sequence>(
        _ bundledSourceIds: S,
        entries: [Attribution] = AttributionCatalog.entries
    ) throws where S.Element == String {
        var byId: [String: Attribution] = [:]
        for entry in entries {
            guard byId[entry.sourceId] == nil else {
                throw IncompleteAttribution(sourceId: entry.sourceId, reason: "has more than one entry")
            }
            byId[entry.sourceId] = entry
        }

        for sourceId in bundledSourceIds {
            guard let entry = byId[sourceId] else {
                throw MissingAttribution(sourceId: sourceId)
            }
            guard !entry.title.isEmpty, !entry.author.isEmpty, !entry.sourceURL.isEmpty else {
                throw IncompleteAttribution(sourceId: sourceId, reason: "is missing a title, author or source link")
            }
            guard !entry.licenses.isEmpty, entry.licenses.allSatisfy({ !$0.name.isEmpty && !$0.url.isEmpty }) else {
                throw IncompleteAttribution(sourceId: sourceId, reason: "is missing a licence name or link")
            }
            if entry.isModified, (entry.modificationNote ?? "").isEmpty {
                throw IncompleteAttribution(sourceId: sourceId,
                                            reason: "is marked as modified without saying what changed")
            }
        }
    }
}
