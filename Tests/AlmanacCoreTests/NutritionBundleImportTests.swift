import XCTest
@testable import AlmanacCore

/// Importing the pipeline's bundle into the nutrition reference tables and reading
/// it back. The bundle is tools/nutrition/fixtures/bundle_v1.sql, written by the
/// pipeline's own union and bundle stages — this is the cross-language contract.
final class NutritionBundleImportTests: XCTestCase {

    private static let fixture = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()  // AlmanacCoreTests
        .deletingLastPathComponent()  // Tests
        .deletingLastPathComponent()  // package root
        .appendingPathComponent("tools/nutrition/fixtures/bundle_v1.sql")

    /// A bundle file built from the fixture, optionally altered by SQL that bypasses
    /// the bundle's own CHECK constraints — a bundle that never went through the pipeline.
    private func bundle(altered alteration: String? = nil) throws -> String {
        let path = NSTemporaryDirectory() + "almanac-bundle-\(UUID().uuidString).sqlite"
        addTeardownBlock { try? FileManager.default.removeItem(atPath: path) }
        let file = try Database(path: path)
        try file.execute(String(contentsOf: Self.fixture, encoding: .utf8))
        if let alteration { try file.execute("PRAGMA ignore_check_constraints = ON;\n" + alteration) }
        try file.execute("PRAGMA journal_mode = DELETE;")
        return path
    }

    private func migrated() throws -> Database {
        let db = try Database.inMemory()
        try MigrationRunner(migrations: AlmanacMigrations.all).migrate(db)
        return db
    }

    private func ref(_ text: String) -> SourceIdentifier { SourceIdentifier(parsing: text)! }

    func testTheShippedReferenceInstallsOnceAndBecomesSearchable() throws {
        let db = try migrated()

        let report = try XCTUnwrap(NutritionReferenceBundle.installIfNeeded(into: db))
        XCTAssertEqual(report.namespaces, [.almanac, .ciqual, .cofid, .usda])
        XCTAssertGreaterThan(report.foodCount, 1_000)
        let catalog = NutritionCatalog(db: db)
        XCTAssertFalse(try catalog.search("apple").isEmpty)
        let foodBefore = try XCTUnwrap(catalog.food(ref("usda:2346403")))

        XCTAssertNil(try NutritionReferenceBundle.installIfNeeded(into: db))
        XCTAssertEqual(try catalog.food(ref("usda:2346403")), foodBefore)
        XCTAssertEqual(try db.query("SELECT COUNT(*) AS n FROM nutrition_reference_import;").first?.int("n"), 1)
    }

    /// A dish can be authored on the database a device actually has.
    ///
    /// The shipped bundle carried no `almanac` source row until its regional
    /// dishes (2026-10-17), and `nutrition_food.namespace` references `nutrition_source`.
    /// `NutritionDishTests` seeds the row by hand, with a comment saying the
    /// bundle always carries it — which was true of the test fixture and false of
    /// the shipped file. So every `create` on a device failed its foreign key,
    /// while every test of `create` passed. Added 2026-10-06, failing before
    /// `NutritionDishEditor.create` learned to write the row itself.
    func testADishCanBeCreatedOnTheShippedReference() throws {
        let db = try migrated()
        _ = try XCTUnwrap(NutritionReferenceBundle.installIfNeeded(into: db))

        let editor = NutritionDishEditor(db: db)
        let dish = try editor.create(localID: "shipped-reference-dish", nameText: "Rice bowl")
        try editor.setRecipe([DishComponent(ref("usda:2346403"), grams: 100)], for: dish)
        XCTAssertEqual(try editor.dishes().map(\.ref), [dish])

        // And a later install of the same bundle keeps it, which is the reason the
        // importer never deletes the `almanac` source.
        XCTAssertNil(try NutritionReferenceBundle.installIfNeeded(into: db))
        XCTAssertEqual(try editor.components(of: dish).map(\.ref), [ref("usda:2346403")])
    }

    /// Slice 8: the shipped regional dishes are findable in English, in Arabic
    /// and by transliteration, and are not listed as the person's own dishes.
    func testTheShippedRegionalDishesAreSearchableAndNotThePersonsOwn() throws {
        let db = try migrated()
        _ = try XCTUnwrap(NutritionReferenceBundle.installIfNeeded(into: db))
        let catalog = NutritionCatalog(db: db)
        let kabsa = ref("almanac:regional-chicken-kabsa")
        for query in ["kabsa", "كبسة", "kabsat"] {
            XCTAssertTrue(try catalog.search(query).map(\.ref).contains(kabsa), query)
        }
        XCTAssertNotNil(try catalog.energy(for: kabsa, basis: .per100g))
        XCTAssertEqual(try NutritionDishEditor(db: db).dishes(), [])
    }

    /// Full coverage is 30 dishes (CONTEXT.md, "The first regional dishes"). Each
    /// is found by its English, Arabic and transliterated name, and carries every
    /// nutrient the calorie sum needs.
    func testThirtyRegionalDishesShipAndTheSecondFifteenAreSearchable() throws {
        let db = try migrated()
        _ = try XCTUnwrap(NutritionReferenceBundle.installIfNeeded(into: db))
        XCTAssertEqual(try db.query(
            "SELECT COUNT(*) AS n FROM nutrition_food WHERE food_ref LIKE 'almanac:regional-%';"
        ).first?.int("n"), 30)

        let catalog = NutritionCatalog(db: db)
        let names: [(String, [String])] = [
            ("chicken-mandi", ["mandi", "مندي"]), ("lamb-machboos", ["machboos", "مجبوس"]),
            ("maqluba", ["maqluba", "مقلوبة"]), ("thareed", ["thareed", "ثريد"]),
            ("margoog", ["margoog", "مرقوق"]), ("kibbeh", ["kibbeh", "كبة"]),
            ("musakhan", ["musakhan", "مسخن"]), ("mutabbaq", ["mutabbaq", "مطبق"]),
            ("molokhia-chicken", ["molokhia", "ملوخية"]), ("okra-stew", ["bamia", "بامية"]),
            ("kofta", ["kofta", "كفتة"]), ("koshari", ["koshari", "كشري"]),
            ("basbousa", ["basbousa", "بسبوسة"]), ("chickpea-fatteh", ["fatteh", "فتة"]),
            ("sayadieh", ["sayadieh", "صيادية"]),
        ]
        for (id, queries) in names {
            let dish = ref("almanac:regional-\(id)")
            for query in queries {
                XCTAssertTrue(try catalog.search(query).map(\.ref).contains(dish), "\(id): \(query)")
            }
            let energy = try XCTUnwrap(try catalog.energy(for: dish, basis: .per100g), id)
            XCTAssertGreaterThan(energy.kilocalories, 0, id)
            XCTAssertEqual(energy.inputsTakenAsZero, [], id)
        }
    }

    func testEveryBundledFoodIsReadableThroughTheCatalog() throws {
        let db = try migrated()
        let report = try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        XCTAssertEqual(report.namespaces, [.almanac, .ciqual, .cofid, .usda])
        XCTAssertEqual(report.foodCount, 8)

        let catalog = NutritionCatalog(db: db)
        let bread = try XCTUnwrap(try catalog.food(ref("ciqual:900001")))
        XCTAssertEqual(bread.primaryName, "Fixture bread, white")
        XCTAssertEqual(bread.names["fr"], "Pain blanc (fixture)")
        XCTAssertEqual(bread.licenceGroup, .attribution)
        let values = Dictionary(uniqueKeysWithValues:
            try catalog.values(for: bread.ref, basis: .per100g).map { ($0.nutrientID, $0) })
        XCTAssertEqual(values["fat_total"]?.qualifier, .belowLOQ)
        XCTAssertEqual(values["fat_total"]?.amount, 0.5)
        XCTAssertEqual(values["fat_total"]?.sourceValue, "< 0,5")
        XCTAssertEqual(values["alcohol"]?.qualifier, .notAnalysed)
        XCTAssertNil(values["alcohol"]?.amount, "CIQUAL '-' is never 0")
        XCTAssertEqual(values["protein"]?.confidence, "A")
        XCTAssertNil(try catalog.food(ref("ciqual:404")))
    }

    func testCaloriesForImportedFoods() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        let catalog = NutritionCatalog(db: db)
        // 4 × 9.01 + 9 × 0 ("< 0,5") + 4 × (50.3 + 3.1) + 7 × 0 ("-") = 36.04 + 213.6 = 249.64
        let bread = try XCTUnwrap(try catalog.energy(for: ref("ciqual:900001"), basis: .per100g))
        XCTAssertEqual(bread.kilocalories, 249.64, accuracy: 1e-9)
        XCTAssertEqual(bread.inputsTakenAsZero, ["alcohol", "fat_total"])
        // 4 × 13.2 + 9 × 6.5 + 4 × 67.7 = 382.1 — not the published 379
        XCTAssertEqual(try catalog.energy(for: ref("usda:900001"), basis: .per100g)?.kilocalories ?? 0,
                       382.1, accuracy: 1e-9)
        // CoFID with no AOAC fibre row: the publisher's own 151, labelled as the publisher's
        let fruit = try XCTUnwrap(try catalog.energy(for: ref("cofid:900-001"), basis: .per100g))
        XCTAssertEqual(fruit.method, .publisherReported)
        XCTAssertEqual(fruit.kilocalories, 151)
        // Wine is published per 100 mL: 4 × (0.2 × 0.9375 + 0) + 7 × 10.7 = 75.65, and there is no per 100 g figure
        XCTAssertEqual(try catalog.energy(for: ref("cofid:900-002"), basis: .per100ml)?.kilocalories ?? 0,
                       75.65, accuracy: 1e-9)
        XCTAssertNil(try catalog.energy(for: ref("cofid:900-002"), basis: .per100g))
        XCTAssertEqual(try catalog.bases(for: ref("ciqual:900002")), [.per100g, .per100ml])
    }

    func testNativeRowsShipAsGroupN() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        let catalog = NutritionCatalog(db: db)
        let dish = try XCTUnwrap(try catalog.food(ref("almanac:fixture-dish")))
        XCTAssertEqual(dish.licenceGroup, .native)
        XCTAssertEqual(dish.names["ar"], "طبق تجريبي")
        // 4 × 10 + 9 × 8 + 4 × (20 + 2) = 40 + 72 + 88 = 200
        XCTAssertEqual(try catalog.energy(for: dish.ref, basis: .per100g)?.kilocalories ?? 0, 200,
                       accuracy: 1e-9)
    }

    func testARepeatedPublisherCodeStaysTwoFoods() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        XCTAssertEqual(try NutritionCatalog(db: db).food(ref("cofid:900-004@row9"))?.primaryName,
                       "Fixture vegetable, repeated publisher code")
    }

    private func foodCount(_ db: Database) throws -> Int64? {
        try db.query("SELECT COUNT(*) AS n FROM nutrition_food;").first?.int("n")
    }

    // Processing Design v0.1 §1 and §5, enforced again on the device: a restricted row
    // fails the import loudly and by name, and nothing already imported changes.
    func testARestrictedRowFailsTheImportAndChangesNothing() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        let tampered = try bundle(altered:
            "UPDATE nutrition_food SET licence_group = 'D' WHERE food_ref = 'cofid:900-001';")
        XCTAssertThrowsError(try NutritionReferenceImporter(db: db).importBundle(at: tampered)) { error in
            XCTAssertTrue(error is LicenceViolation, "\(error)")
            XCTAssertTrue("\(error)".contains("cofid:900-001"), "\(error)")
        }
        XCTAssertEqual(try NutritionCatalog(db: db).food(ref("cofid:900-001"))?.licenceGroup, .attribution)
        XCTAssertEqual(try foodCount(db), 8)
    }

    // Group B ships, but USDA is group A: a bundle saying otherwise was not built by the pipeline.
    func testALicenceGroupThatDisagreesWithItsNamespaceIsRefused() throws {
        for alteration in ["UPDATE nutrition_food SET licence_group = 'B' WHERE food_ref = 'usda:900001';",
                           "UPDATE nutrition_value SET licence_group = 'B' WHERE food_ref = 'usda:900001';",
                           "UPDATE nutrition_source SET licence_group = 'B' WHERE namespace = 'usda';"] {
            let db = try migrated()
            XCTAssertThrowsError(try NutritionReferenceImporter(db: db).importBundle(at: bundle(altered: alteration)),
                                 alteration)
            XCTAssertEqual(try foodCount(db), 0, alteration)
        }
    }

    func testQualifierMeaningsMustBeSwiftsOwn() throws {
        let db = try migrated()
        let drifted = try bundle(altered:
            "UPDATE nutrition_qualifier SET has_quantity = 1 WHERE qualifier = 'not_analysed';")
        XCTAssertThrowsError(try NutritionReferenceImporter(db: db).importBundle(at: drifted)) {
            XCTAssertTrue("\($0)".contains("not_analysed"), "\($0)")
        }
        XCTAssertEqual(try foodCount(db), 0)
    }

    func testAnUnsupportedSchemaOrAMissingFileIsRefused() throws {
        let db = try migrated()
        XCTAssertThrowsError(try NutritionReferenceImporter(db: db).importBundle(at: bundle(altered:
            "UPDATE bundle_meta SET value = '2' WHERE key = 'schema_version';")))
        let missing = NSTemporaryDirectory() + "almanac-no-such-bundle-\(UUID().uuidString).sqlite"
        XCTAssertThrowsError(try NutritionReferenceImporter(db: db).importBundle(at: missing))
        XCTAssertFalse(FileManager.default.fileExists(atPath: missing), "ATTACH must not have created it")
    }

    // MARK: - The shipped file is only ever read

    /// Runs `body` when the importer asks for the time, which it does once, inside its
    /// transaction. That makes two imports overlap on purpose, on one thread.
    private final class ClockInsideTheImport: Clock, @unchecked Sendable {
        private let body: () -> Void
        init(_ body: @escaping () -> Void) { self.body = body }
        var now: Date { body(); return Date(timeIntervalSince1970: 1_790_000_000) }
    }

    /// Two databases can import one file at the same moment. `BEGIN IMMEDIATE` locks
    /// every attached database that can be written, so the second import used to wait
    /// for the whole of the first and give up with "database is locked" (GitHub run
    /// 52409674782, 2026-12-28, where the first took longer than the five second wait).
    func testTwoImportsOfTheSameFileDoNotWaitForEachOther() throws {
        let path = try bundle()
        let first = try migrated(), second = try migrated()
        try second.execute("PRAGMA busy_timeout = 50;")

        var overlapping: Result<NutritionImportReport, Error>?
        let clock = ClockInsideTheImport {
            overlapping = Result { try NutritionReferenceImporter(db: second).importBundle(at: path) }
        }
        try NutritionReferenceImporter(db: first, clock: clock).importBundle(at: path)

        XCTAssertEqual(try XCTUnwrap(overlapping).get().foodCount, 8)
        XCTAssertEqual(try foodCount(first), 8)
        XCTAssertEqual(try foodCount(second), 8)
    }

    /// The strongest lock another connection can hold on the file does not matter either,
    /// in the journal mode the bundle ships in or in WAL.
    func testAnImportIgnoresALockHeldOnTheFile() throws {
        for mode in ["DELETE", "WAL"] {
            let path = try bundle()
            let holder = try Database(path: path)
            try holder.execute("PRAGMA journal_mode = \(mode); BEGIN EXCLUSIVE;")
            let db = try migrated()
            try db.execute("PRAGMA busy_timeout = 50;")
            XCTAssertEqual(try NutritionReferenceImporter(db: db).importBundle(at: path).foodCount, 8, mode)
            try holder.execute("ROLLBACK;")
        }
    }

    /// The app's own folder cannot be written to, so the file must open there in any
    /// journal mode, unchanged and with no `-wal`, `-shm` or `-journal` beside it.
    func testABundleInAnyJournalModeImportsFromAFolderThatCannotBeWrittenTo() throws {
        let files = FileManager.default
        for mode in ["DELETE", "TRUNCATE", "PERSIST", "WAL"] {
            let folder = NSTemporaryDirectory() + "almanac-read-only-\(UUID().uuidString)"
            try files.createDirectory(atPath: folder, withIntermediateDirectories: true)
            addTeardownBlock {
                try? files.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder)
                try? files.removeItem(atPath: folder)
            }
            let source = try bundle()
            try Database(path: source).execute("PRAGMA journal_mode = \(mode);")
            let path = folder + "/bundle.sqlite"
            try files.copyItem(atPath: source, toPath: path)
            try files.setAttributes([.posixPermissions: 0o444], ofItemAtPath: path)
            try files.setAttributes([.posixPermissions: 0o555], ofItemAtPath: folder)
            let before = try SHA256File.hex(ofFileAt: path)

            let report = try NutritionReferenceImporter(db: migrated()).importBundle(at: path)
            XCTAssertEqual(report.foodCount, 8, mode)
            XCTAssertEqual(try SHA256File.hex(ofFileAt: path), before, mode)
            XCTAssertEqual(try files.contentsOfDirectory(atPath: folder), ["bundle.sqlite"], mode)
        }
    }

    /// The file is named to SQLite as a URI, where these characters mean something else
    /// unless they are escaped: `?` starts the options, `#` ends the name, `%41` is "A".
    func testABundleWhoseNameHasSpacesAndURICharactersImports() throws {
        let folder = NSTemporaryDirectory() + "almanac bundle \(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(atPath: folder) }
        for name in ["with space", "a?mode=memory", "a#b", "100%", "%41", "a&b=c;d+e", "it's \"q\"", "طبق é"] {
            let path = folder + "/\(name).sqlite"
            try FileManager.default.copyItem(atPath: bundle(), toPath: path)
            XCTAssertEqual(try NutritionReferenceImporter(db: migrated()).importBundle(at: path).foodCount, 8, name)
        }
    }

    /// The check for a missing file is not all that stands in the way: attaching a path
    /// with nothing there must fail rather than leave an empty database behind.
    func testAttachingAMissingFileDoesNotCreateIt() throws {
        let missing = NSTemporaryDirectory() + "almanac-no-such-bundle-\(UUID().uuidString).sqlite"
        addTeardownBlock { try? FileManager.default.removeItem(atPath: missing) }
        XCTAssertThrowsError(try NutritionReferenceImporter(db: migrated())
            .importBundle(at: missing, bundleSHA256: "none"))
        XCTAssertFalse(FileManager.default.fileExists(atPath: missing))
    }

    // Names are folded with Laboratory's TextFold, so case, accents and Arabic letter
    // variants do not decide whether a food is found.
    func testSearchMatchesEveryLanguageFoldedAndReturnsEachFoodOnce() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        let catalog = NutritionCatalog(db: db)
        XCTAssertEqual(try catalog.search("PÂIN").map(\.ref), [ref("ciqual:900001")], "French name, folded")
        XCTAssertEqual(try catalog.search("طبق").map(\.ref), [ref("almanac:fixture-dish")], "Arabic name")
        XCTAssertEqual(try catalog.search("bread").map(\.ref), [ref("ciqual:900001")],
                       "matched in English only once, though it has two names")
        XCTAssertEqual(try catalog.search("fixture", limit: 3).count, 3)
        XCTAssertEqual(try catalog.search("fixture").count, 8)
        XCTAssertEqual(try catalog.search("  ").count, 0)
        XCTAssertEqual(try catalog.search("100%").count, 0, "LIKE wildcards in a query are literal")
    }

    // Removing a whole source stays one step (§3): the next bundle without it removes it here too.
    func testReimportingReplacesAndDropsARemovedSource() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        let withoutCoFID = try bundle(altered: """
            DELETE FROM nutrition_value WHERE food_ref LIKE 'cofid:%';
            DELETE FROM nutrition_food_name WHERE food_ref LIKE 'cofid:%';
            DELETE FROM nutrition_portion WHERE food_ref LIKE 'cofid:%';
            DELETE FROM nutrition_food WHERE namespace = 'cofid';
            DELETE FROM nutrition_source WHERE namespace = 'cofid';
            """)
        let report = try NutritionReferenceImporter(db: db).importBundle(at: withoutCoFID)
        XCTAssertEqual(report.namespaces, [.almanac, .ciqual, .usda])
        XCTAssertNil(try NutritionCatalog(db: db).food(ref("cofid:900-001")))
        XCTAssertEqual(try db.query("SELECT COUNT(*) AS n FROM nutrition_reference_import;").first?.int("n"), 2)
    }

    // MARK: - Portion-schema reconciliation (Ticket 5, nutrition.md §8)

    /// `household_measure` rows import into the same `nutrition_portion` table
    /// `addPortion` already writes to — readable through `portions(of:)` and
    /// `grams(of:...)` exactly like a locally-added measure.
    func testHouseholdMeasureRowsImportAndResolveToGrams() throws {
        let db = try migrated()
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        let catalog = NutritionCatalog(db: db)
        let apple = ref("usda:900001")

        let portions = try catalog.portions(of: apple)
        XCTAssertEqual(Set(portions.map(\.unitText)), ["cup", "tablespoon"])

        // "1 cup" weighs 156 g: 1 cup requested weighs 156 g.
        let cupGrams = try XCTUnwrap(try catalog.grams(of: apple, amount: 1, unit: "cup"))
        XCTAssertEqual(cupGrams, 156, accuracy: 1e-9)
        // "2 tablespoon, chopped" weighs 33.9 g — the modifier narrows to the
        // right row rather than the unmodified one (there is no unmodified
        // tablespoon row in this fixture, but the principle is what's tested).
        let tablespoonGrams = try XCTUnwrap(
            try catalog.grams(of: apple, amount: 2, unit: "tablespoon", modifier: "chopped"))
        XCTAssertEqual(tablespoonGrams, 33.9, accuracy: 1e-9)
        // Plural matching, same as a locally-added portion.
        let cupsGrams = try XCTUnwrap(try catalog.grams(of: apple, amount: 3, unit: "cups"))
        XCTAssertEqual(cupsGrams, 468, accuracy: 1e-9)
    }

    /// `specific_gravity` and `edible_proportion` are per reference food, not
    /// per dish — `nutrition_food_factor` (Migration027), read back through
    /// `NutritionCatalog.foodFactor(of:kind:)`.
    func testDensityAndEdibleProportionImportIntoFoodFactor() throws {
        let db = try migrated()
        // The fixture already carries a real edible_proportion row; add a
        // specific_gravity row for the same food so both kinds are covered —
        // a legitimate row, not a constraint-bypassing alteration.
        let withGravity = try bundle(altered: """
            INSERT INTO nutrition_portion VALUES
                ('cofid:900-001', 'specific_gravity', 'g_per_ml', NULL, 1.03, 'measured', NULL,
                 '1.03', 'g_per_ml', '', '', '1.2 Factors!row 4', 'B');
            """)
        try NutritionReferenceImporter(db: db).importBundle(at: withGravity)
        let catalog = NutritionCatalog(db: db)
        let food = ref("cofid:900-001")

        let edible = try XCTUnwrap(try catalog.foodFactor(of: food, kind: .edibleProportion))
        XCTAssertEqual(edible.value, 0.65)
        XCTAssertEqual(edible.qualifier, .measured)
        XCTAssertEqual(edible.licenceGroup, .attribution)

        let gravity = try XCTUnwrap(try catalog.foodFactor(of: food, kind: .specificGravity))
        XCTAssertEqual(gravity.value, 1.03)

        // A food with neither kind reads back nil, not a crash or a stray row.
        XCTAssertNil(try catalog.foodFactor(of: ref("usda:900001"), kind: .edibleProportion))
    }

    /// CoFID's `N` ("not analysed") reuses the qualifier token system, same as
    /// a nutrient value: a token never becomes a number.
    func testAQualifierOnlyFactorRowHasNoValue() throws {
        let db = try migrated()
        let notAnalysed = try bundle(altered: """
            UPDATE nutrition_portion
            SET value = NULL, qualifier = 'not_analysed', source_value = 'N'
            WHERE food_ref = 'cofid:900-001' AND kind = 'edible_proportion';
            """)
        try NutritionReferenceImporter(db: db).importBundle(at: notAnalysed)
        let factor = try XCTUnwrap(try NutritionCatalog(db: db)
            .foodFactor(of: ref("cofid:900-001"), kind: .edibleProportion))
        XCTAssertNil(factor.value, "a token is never coerced into a number")
        XCTAssertEqual(factor.qualifier, .notAnalysed)
    }

    /// Reimporting is still one step (§3): portions and factors are replaced
    /// with the food they belong to, never doubled — and a device-authored
    /// dish's own portion, added through `addPortion` and untouched by the
    /// bundle, survives a reimport exactly like `nutrition_dish` itself does.
    func testReimportingDoesNotDuplicatePortionsOrFactorsAndPreservesADishsOwnPortion() throws {
        let db = try migrated()
        let catalog = NutritionCatalog(db: db)
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())

        XCTAssertEqual(try catalog.portions(of: ref("usda:900001")).count, 2,
                       "re-running the same import must not double the two USDA rows")
        XCTAssertEqual(try db.query("SELECT COUNT(*) AS n FROM nutrition_food_factor;").first?.int("n"), 1)

        // A device-authored dish — marked by a `nutrition_dish` row, the same
        // way `NutritionDishEditor` marks one, and never shipped by the
        // bundle at all (unlike `almanac:fixture-dish`, which the fixture
        // ships as ordinary native reference data and is therefore replaced
        // like any other food) — keeps its own portion across a reimport,
        // the same protection `nutrition_food`/`nutrition_value` already
        // give a `nutrition_dish` row.
        let dishRef = "almanac:test-dish"
        try db.run("""
            INSERT INTO nutrition_food (food_ref, namespace, local_id, licence_group, food_group_code,
                                        food_group_name, source_record)
            VALUES (?, 'almanac', 'test-dish', 'N', '', '', 'test');
            """, [.text(dishRef)])
        try db.run("""
            INSERT INTO nutrition_dish (food_ref, yield_grams, edible_proportion, created_at, updated_at)
            VALUES (?, NULL, NULL, '2026-09-18T00:00:00Z', '2026-09-18T00:00:00Z');
            """, [.text(dishRef)])
        try catalog.addPortion(NutritionPortion(foodRef: ref(dishRef), amount: 1, unitText: "serving",
                                                 gramWeight: 250, licenceGroup: .native))
        try NutritionReferenceImporter(db: db).importBundle(at: bundle())
        XCTAssertEqual(try catalog.grams(of: ref(dishRef), amount: 1, unit: "serving"), 250,
                       "a device-authored dish's own portion must survive a reimport")
    }
}
