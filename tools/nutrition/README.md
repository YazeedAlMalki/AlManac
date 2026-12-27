# Almanac nutrition pipeline

Builds the calorie reference database from the licence-cleared food-composition
sources in the food-data lake (`~/ALManac-food-data`, override with
`ALMANAC_FOOD_DATA` or `--lake`). This file is the contract every stage and
every source module honours. The design it implements is
`~/ALManac-food-data/PROCESSING_DESIGN.md` (Processing Design v0.1); section
references below (§n) point there.

## Scope of this phase

| Source | Namespace | Group | What is canonicalised |
|---|---|---|---|
| USDA FoodData Central 2026-04-30 | `usda` | A | Foundation Foods listed in `foundation_food.csv` (395), SR Legacy foods listed in `sr_legacy_food.csv`, FNDDS foods listed in `survey_fndds_food.csv`. Branded and the 74 unlisted Foundation records are left in raw or excluded, not canonicalised. |
| ANSES-CIQUAL 2025 | `ciqual` | B | All 3,484 foods |
| CoFID 2021 | `cofid` | B | All 2,887 rows of `1.3 Proximates` |
| AFCD Release 3 | `afcd` | C | All 1,588 foods, per 100 g and (213 liquids) per 100 mL. **Never ships**: FSANZ's Data User Licence Agreement is based on CC BY-SA 3.0 AU, which is share-alike (`docs/adr/0002`). `all` skips it; `union` withholds it; `union --all-groups` keeps it for local research and `bundle` then refuses. |
| Almanac-native | `almanac` | N | Regional dishes authored in `native/*.csv` (30); see "Almanac-native dishes" |

Canonical nutrients are only what calorie calculation needs (energy, protein,
fat, carbohydrate, fibre, alcohol). The dictionary splits some of these into
more than one canonical nutrient where sources publish different quantities
under the same name — see "Carbohydrate" below.

`almanac` canonicalises recipes of the other shippable sources' canonical foods,
so `all` runs it last; `canonicalise almanac` on its own needs them in place.

Group C and D sources (Open Food Facts, SFDA, NEVO, TBCA, IFCT, FAO/INFOODS,
Bahrain, Tunisia, Lebanon, INNTA) are never read by this pipeline.

## Stages

```
raw/  (0444, checksummed in manifests/)
  │ extract       per source; verifies every input's sha256 against the
  │               collection manifest first; no renaming, no typing
processed/extracted/{namespace}/     source's own shape, every cell a string
  │ canonicalise  per source, still separate; applies dictionary/ only
processed/canonical/{namespace}/     foods.csv, food_names.csv, values.csv, manifest.json
  │ union         every canonical/{namespace}/ present, re-validated
processed/union/
  │ bundle        the licence assertion, then SQLite
build/almanac.sqlite
```

Each stage writes only its own directory, via a scratch directory that
replaces the previous output only when the stage finishes (`lake.staged_directory`).
Deleting any `canonical/{namespace}/` and re-running `union` + `bundle` removes
that source completely — the property §5 exists to protect.

```sh
cd tools/nutrition
python3 -m almanac_nutrition extract usda        # or ciqual | cofid | afcd
python3 -m almanac_nutrition canonicalise usda
python3 -m almanac_nutrition union
python3 -m almanac_nutrition bundle
python3 -m almanac_nutrition all                 # every source, then union + bundle
python3 -m almanac_nutrition qa                  # independent re-read of every raw cell
python3 -m almanac_nutrition fixture             # regenerate fixtures/bundle_v1.sql
python3 -m almanac_nutrition merge               # one record per real food → food-merges.json + log
python3 -m unittest discover -s tests -t .       # fast; synthetic fixtures only
ALMANAC_NUTRITION_INTEGRATION=1 python3 -m unittest discover -s tests -t .   # + real lake
```

Needs Python ≥ 3.11 with `openpyxl` and `lxml`. Nothing else.

`qa` (`almanac_nutrition/qa.py`) re-reads every mapped raw cell with readers of
its own — it imports no source module — and writes `processed/qa/report.md`.
It exits 1 if any hard check fails: raw-to-canonical fidelity, a token carrying
an amount, a 0 without a raw 0, or a licence group out of place. Energy against
each publisher's own figure and macronutrient sums over 105 g are reported for
review, not enforced.

`fixtures/bundle_v1.sql` is a small synthetic bundle made by the real union and
bundle stages; AlmanacCore's tests import it, so it is the contract between the
two languages. `tests/test_fixture.py` fails if it is stale.

## Dictionary — data, not code (`dictionary/`)

| File | Holds |
|---|---|
| `nutrients.csv` | Canonical nutrients: `nutrient_id`, INFOODS tag, name, unit, description. |
| `nutrient_map.csv` | `(source, source_nutrient_id) → nutrient_id`, with `priority` (when several source columns feed one canonical nutrient), `unit_conversion` (`""` or `kj_to_kcal`), and `numeric_qualifier_override`. |
| `qualifiers.csv` | The closed qualifier vocabulary (§2) and, per qualifier, whether an amount is `null` or `required`. Must equal `NutrientQualifier` in AlmanacCore — a Swift test checks this. |
| `licence_groups.csv` | A, B, C, D, N and whether each may ship. Must agree with `LicenceGroup.isShippable` — a Swift test checks this. |
| `sources.csv` | One row per namespace: dataset id, release, licence, licence group, attribution text. The licence group of every row is taken from here, never from a source module. |
| `derivation_qualifiers.csv` | A source's own per-value derivation code → qualifier (USDA's 80 codes; AFCD's food-level derivation). |
| `value_tokens.csv` | Exact non-numeric cell tokens → qualifier (`cofid Tr`, `cofid N`, `ciqual traces`, `ciqual -`). Tokens may only map to qualifiers whose amount is `null`. |

`dictionary.load()` cross-checks all seven and fails with every problem at
once. Its SHA-256 is recorded in every canonical manifest; `union` refuses a
canonical directory built against a different dictionary.

## Canonical format (`processed/canonical/{namespace}/`)

UTF-8 CSV, header row, `\n` line endings, rows sorted by key. Empty string
means absent.

`foods.csv` — `food_ref, namespace, local_id, licence_group, food_group_code, food_group_name, source_record`
- `food_ref` is `namespace:local_id` (§3). `local_id` is the publisher's
  identifier, verbatim. If a publisher repeats an identifier within one
  release, **every** occurrence becomes `{id}@row{n}` (`n` = spreadsheet row);
  nothing is dropped or merged. (CoFID 2021 reuses `13-669` for two foods.)
- `licence_group` must equal `sources.csv` for the namespace.
- `source_record` says where the row came from (`food.csv fdc_id=321358`,
  `1.3 Proximates!row 674`, …).

`food_names.csv` — `food_ref, language, name, is_primary`
- One name per language; exactly one primary (`1`) per food. Languages are
  lower-case ISO 639 codes (`en`, `fr`, later `ar`).

`values.csv` — `food_ref, nutrient_id, basis, amount, qualifier, confidence, source_value, source_nutrient_id, source_unit, licence_group`
- The value model of §2 plus `basis`. Unique on `(food_ref, nutrient_id, basis)`.
- `basis` is `per_100g` or `per_100ml` — a column, never an assumption (§4).
- `amount` is in the canonical unit, `repr(float)`, empty only for
  qualifiers whose amount rule is `null` (`trace`, `not_analysed`).
- `source_value` is the original cell, unparsed (whitespace trimmed; XLSX
  numeric cells as the shortest round-trip decimal of the stored double).
  It is never empty.
- `source_nutrient_id` / `source_unit` are the source's own, verbatim.
- `confidence` is the source's own per-value quality or derivation marker,
  verbatim: USDA derivation code (`A`, `NC`), CIQUAL `code_confiance` (`A`–`D`),
  AFCD food-level derivation (`Analysed`), empty for CoFID.

`portions.csv` — `food_ref, kind, unit, amount, value, qualifier, confidence, source_value, source_unit, description, modifier, source_record, licence_group`
- Household-measure-to-gram conversion (Processing Design v0.1 §4), independent
  of `values.csv` and validated separately (`model.validate_portions`) so a
  source with none is unaffected. `kind` is one of:
  - `household_measure` (USDA `food_portion`): `amount` of `unit` (a named
    measure, e.g. `"cup"`) weighs `value` grams. Several rows per food are
    normal — USDA genuinely carries more than one "1 cup".
  - `specific_gravity` (CoFID "1.2 Factors"): the food's density, `value` g
    per mL, `unit` fixed at `"g_per_ml"`. Converts a volume measure to grams
    for any CoFID food, not just ones with a listed household measure.
  - `edible_proportion` (CoFID "1.2 Factors"): the fraction of a gross weight
    that is edible, `unit` fixed at `"fraction"`, `value` in `(0, 1]`.
  `amount` is only ever present for `household_measure` — the other two kinds
  are food-level factors, not a quantity of a unit. Unique on
  `(food_ref, kind, source_record)`.

`manifest.json` — namespace, dataset, release, licence group, dictionary
SHA-256, inputs with SHA-256, output SHA-256s, counts by nutrient / qualifier /
basis, and `notes` (exclusions with reasons, collisions, anything a reviewer
must see).

### Blank cells produce no row

A blank cell (or an absent USDA `food_nutrient` row) means the source says
nothing, and produces **no value row**. A token that says "no number" (`N`,
`-`) produces a row with `amount` empty. Those are different facts and both
survive.

## Qualifying a value — one function, in this order (`values.qualify`)

1. Exact token from `value_tokens.csv` → that qualifier, `amount` empty.
   **A token never becomes 0.**
2. Bound prefix (CIQUAL `< x`) → `below_loq`, `amount` = x (the bound).
3. Anything that is not a plain finite decimal → **the stage fails**
   (`UnrecognisedValue`). No cell is guessed at. The one exception is a
   negative number (`NegativeAmount`): it is not a quantity, so it produces
   no row and the source module records it in `notes.rejected_values`. It is
   never stored and never clamped to 0. (USDA publishes negative
   "carbohydrate, by difference" when the other proximates exceed 100 g.)
4. Explicit zero → `zero_reported`, `amount` 0.
5. `numeric_qualifier_override` from the mapping row (all published energy
   values are `calculated_factor` — no food table measures energy).
6. The source's derivation code via `derivation_qualifiers.csv`.
7. Otherwise `measured`.

Then `unit_conversion` (kJ → kcal is ÷ 4.184). Where several source columns
map to one canonical nutrient, the lowest `priority` that carries a quantity
wins; if none does, the lowest priority's marker is kept (`values.select`).

Every canonical row set is re-validated before it is written
(`model.validate`), including an independent check that **an amount of 0
only ever comes from a cell that says 0**.

## Source rules

### USDA (`sources/usda.py`) — reference implementation
- Inputs: `FoodData Central United States/FoodData_Central_csv_2026-04-30/*.csv`
  (manifest `usda`).
- Extract: `food.csv` rows with `data_type` `foundation_food` (469),
  `sr_legacy_food` or `survey_fndds_food`, their `food_nutrient`,
  `food_portion` and `input_food` rows, plus the lookup tables whole
  (`foundation_food`, `sr_legacy_food`, `survey_fndds_food`, `nutrient`,
  `food_nutrient_derivation`, `food_category`, `wweia_food_category`,
  `measure_unit`). One namespace for all three: `usda:<fdc_id>`.
- Canonicalise: foods listed in their type's own file — `foundation_food.csv`
  (395), `sr_legacy_food.csv`, `survey_fndds_food.csv`. Unlisted ones are
  recorded in `manifest.json` `notes.excluded` (the 74 Foundation records; 68
  share a description with a listed record — superseded versions); counts per
  type in `notes.foods_by_data_type`.
- Codes: `source_record` is `food.csv fdc_id=…; <listing file> <column>=<code>`,
  the code being Foundation's or SR Legacy's `NDB_number` or FNDDS's
  `food_code`. An FNDDS food with exactly one `input_food` row also records
  `input_food.csv sole input fdc_id=… sr_code=…`: that food is its one
  ingredient as eaten. The food de-duplication stage reads these
  (`merge.py`).
- Groups: Foundation and SR Legacy from `food_category.csv`; FNDDS from
  `survey_fndds_food.wweia_category_code` → `wweia_food_category.csv`.
- Values per 100 g; qualifier from `derivation_id` → code →
  `derivation_qualifiers.csv`; `confidence` = the code. Blank code: Foundation
  and SR Legacy → `measured`; FNDDS → `calculated_recipe` (FNDDS values are
  calculated from its ingredients; key `<none: survey_fndds_food>` in the
  dictionary, `confidence` stays empty — no code is invented).
- Portions: `food_portion` rows for listed foods, `measure_unit_id` resolved
  to its name via `measure_unit.csv`. `kind` `household_measure`;
  `confidence` = `data_points`. SR Legacy and FNDDS use measure unit 9999
  "undetermined" and name the measure themselves, so the unit is
  `portion_description` (FNDDS: "1 cup") or else `modifier` (SR Legacy:
  "cup, chopped"). FNDDS leaves `amount` blank — the count is in the
  description — so its amount is 1 (one "1 cup"). SR Legacy writes `0.0` beside
  a named measure (18 rows) and means one of it, so a zero amount there is 1. A 9999 row with neither
  word is not a portion; it is listed in `notes.portions_with_no_measure_name`.

### CIQUAL (`sources/ciqual.py`)
- Inputs: `raw/ciqual/2025/{alim,alim_grp,compo,const,sources}_2025_11_03.xml`
  (UTF-8 with BOM, CRLF). Extract each to CSV, one column per element, text
  trimmed, `missing=" "` → empty.
- Foods: every `alim_code`; names `en` (primary, `alim_nom_eng`) and `fr`.
- Values: `teneur` of mapped `const_code`s; decimal comma; tokens `traces`,
  `-`; `< x` → `below_loq`; `confidence` = `code_confiance`. Per 100 g.

### CoFID (`sources/cofid.py`)
- Inputs: `raw/cofid/2021/McCance_Widdowsons_Composition_of_Foods_Integrated_Dataset_2021.xlsx`.
  Extract every sheet verbatim (all three header rows kept).
- Foods: `1.3 Proximates` rows 4+ with a Food Code; name `en`; group code.
- Columns are identified by the code row (row 2: `KCALS`, `PROT`, `FAT`,
  `CHO`, `AOACFIB`, `ALCO`). `Tr` → `trace`, `N` → `not_analysed`, blank → no
  row. Bracketed values `(0.07)` appear only in fatty-acid sheets; one in a
  mapped column fails the stage.
- Basis: `per_100ml` for group codes starting `Q` (alcoholic beverages; user
  guide p.7), otherwise `per_100g`.
- Portions: `1.2 Factors` `Edible proportion` and `Specific gravity`, matched
  to foods by row position against `1.3 Proximates` — the two sheets are
  verified to list foods in the same order before anything is trusted, and
  the stage fails loudly rather than guess if a future release ever disagrees.
  `N` (not analysed) reuses the same token as the nutrient values.

### AFCD (`sources/afcd.py`)
- Inputs: `raw/ausnut/release-3/*.xlsx` (manifest `ausnut`). Extract every sheet.
- Foods: `All solids & liquids per 100 g`; name `en`; `Classification` code.
- Values from that sheet (`per_100g`) and from `Liquids only per 100 mL`
  (`per_100ml`). Columns identified by header text with whitespace collapsed.
  Qualifier from the food-level `Derivation` via `derivation_qualifiers.csv`;
  `confidence` = that derivation. Energy is kJ → kcal.

## Licence guard and bundle

`bundle` fails the build — before any output exists — if any food or value
row has a licence group outside `licence_groups.csv` `shippable = true`
(A, B, N), or a licence group that disagrees with `sources.csv` for its
namespace. It then re-checks the written database and runs
`integrity_check` / `foreign_key_check`. The bundle's own tables also carry
`CHECK (licence_group IN ('A','B','N'))`, so a restricted row cannot be
inserted into it by any route.

Bundle schema version 1 (`bundle.schema_sql`): `bundle_meta`,
`nutrition_source`, `nutrition_nutrient`, `nutrition_qualifier`,
`nutrition_food`, `nutrition_food_name`, `nutrition_value`, `nutrition_portion`.
AlmanacCore's `NutritionReferenceImporter` reads all eight and re-asserts the
licence groups itself. Household measures are copied into `nutrition_portion`;
specific gravity and edible proportion are copied into `nutrition_food_factor`.

## One record per real food (`merge.py`)

The owner's rule (2026-10-19): one record per real food across every
source. `merge` reads a built bundle and writes
`Sources/AlmanacCore/Nutrition/Resources/food-merges.json` (food_ref →
record_ref) and `docs/features/food-merge-log.md`. It changes no bundle row:
every member keeps its names, values, portions and licence, so removing a
source is still removing its rows. AlmanacCore installs the map
(`FoodMergeBundle`, Migration 067) and the search shows one row per record.

Matches, strongest first: **code** (USDA's own links in `source_record`:
Foundation and SR Legacy sharing an NDB number; an FNDDS food whose only
ingredient is an SR Legacy food, unless their profiles disagree), **same** (equal normalised English names,
comma-separated parts in any order), **unsure** (names differing only by
neutral words — `NEUTRAL` — whose nutrient profiles agree within
`TOLERANCE`, against every member of both groups). Values that disagree
beyond the tolerance are listed as conflicts; both stay. The record is the
USDA member if any (Foundation, SR Legacy, FNDDS), then CoFID, CIQUAL, AFCD.
`almanac:` dishes are never merged. Re-run `merge` after every `bundle`.
After `rebuild_from_bundle.py`, pass `--bundle` with the shipped
`almanac.sqlite`: without it `merge` reads the lake's older build, and
`food-merges.json` then carries that file's hash.

## Energy: stored vs calculated

The bundle stores what publishers said: `energy_kcal` (each publisher's
headline figure, using its own factors — not comparable across publishers)
and `energy_general_atwater_kcal` (USDA's own general-Atwater figure).
Almanac's calorie number — general Atwater, 4/4/9/7 kcal/g — is calculated in
AlmanacCore (`GeneralAtwater`), not here, so native entries and reference
foods go through one implementation.

### Carbohydrate

General Atwater applies 4 kcal/g to **total** carbohydrate (by difference,
fibre included). Sources publish different quantities under "carbohydrate",
so the dictionary keeps them apart:

| Canonical | Meaning | From |
|---|---|---|
| `carbohydrate_by_difference` | total, fibre included | USDA 1005 |
| `carbohydrate_available` | sugars + starch (+ polyols) by weight, no fibre — the EU 1169/2011 definition | CIQUAL 31000, AFCD "with sugar alcohols", USDA 1050 |
| `carbohydrate_available_monosaccharide` | same, as monosaccharide equivalents | CoFID CHO |
| `fibre_total_dietary` | AOAC total dietary fibre | USDA 1079/2033, CIQUAL, CoFID AOACFIB, AFCD |

Collapsing them into one "carbohydrate" would under-count every fibre-rich
food outside USDA by 4 kcal per gram of fibre. CoFID's Englyst NSP is a
different measurement and is not mapped.

## Almanac-native dishes (`sources/almanac.py`, `native/`)

Regional dishes Almanac authors. The inputs live in this repository, not the
lake, because Almanac owns them; `extract almanac` copies them in with their
SHA-256s. Save each sheet as UTF-8 CSV with exactly these headings:

| File | Columns |
|---|---|
| `native/dishes.csv` | `dish_id` (lower-case, digits, hyphens), `name_en`, `name_ar`, `transliteration`, `state` (`cooked` or `raw`), `yield_g` (finished weight; blank = the components' sum), `retention` (blank = none applied), `benchmark_ref`, `notes` |
| `native/components.csv` | `dish_id`, `food_ref` (a canonical USDA, CIQUAL, CoFID or AFCD food, e.g. `usda:2346393`), `grams`, `note` |
| `native/portions.csv` | `dish_id`, `amount`, `unit` (e.g. `plate`), `grams` |

A dish becomes `almanac:regional-{dish_id}`, licence group N, food group
`regional`. Its values are the recipe reduced per 100 g of `yield_g`, by the
same rule as AlmanacCore's `NutritionDishEditor.reduce`: a nutrient only when
every component reports it; `not_analysed` makes it unknown; `trace` and
`below_loq` count as 0. Every value is `calculated_recipe`, never `measured`.
The English name carries the transliteration in brackets, so search finds it;
the Arabic name is its own `ar` row. A household measure becomes a
`household_measure` portion, qualifier `borrowed`. `source_record` names the
state, the component count and the benchmark.

**Stops the stage** (nothing is written): a missing column, a bad or repeated
`dish_id`, no `name_en`, a `state` other than cooked/raw, a dish with no
components, a weight that is not a positive number, a component or benchmark
that is not a canonical food of a shippable source (SFDA and Open Food Facts
included), or a source not yet canonicalised.

**Reported** in `processed/native-report.md`, not enforced: no Arabic name; no
household measure; cooked with no `yield_g`; general Atwater (4/4/9/7, `qa.general_atwater`)
more than 15 % from the components' own summed energy, or not computable
because the components share no total-carbohydrate basis; no benchmark, or
more than 20 % from the benchmark's general-Atwater figure; a name (folded:
case, harakat, Arabic letter variants) shared by two dishes. A benchmark is a
comparison, never a source of values.

Without the lake (a cloud session), `rebuild_from_bundle.py` recovers the four
reference sources' canonical rows from the shipped bundle and runs the stages
above on them. With `--no-dishes` it must reproduce the shipped bundle row for
row; it did on 2026-10-17, before the first dishes went in.
