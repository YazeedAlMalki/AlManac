import Foundation
@testable import AlmanacCore

/// A reference food with the per-100 g values a test needs, all "measured".
enum NutritionTestFood {
    static func insert(_ food: SourceIdentifier, _ values: [String: Double], into db: Database) throws {
        try db.run("""
        INSERT INTO nutrition_source (namespace, dataset_id, name, release, licence, licence_group, attribution, url)
        VALUES (?, 'test', 'Test', '2026', 'CC0', 'A', '', '') ON CONFLICT DO NOTHING;
        """, [.text(food.namespace.rawValue)])
        try db.run("""
        INSERT INTO nutrition_food (food_ref, namespace, local_id, licence_group, food_group_code, food_group_name, source_record)
        VALUES (?, ?, ?, 'A', '', '', 'fixture');
        """, [.text(food.description), .text(food.namespace.rawValue), .text(food.localID)])
        for (nutrient, amount) in values {
            try db.run("""
            INSERT INTO nutrition_nutrient (nutrient_id, infoods_tag, name, unit, description)
            VALUES (?, ?, ?, 'g', '') ON CONFLICT(nutrient_id) DO NOTHING;
            """, [.text(nutrient), .text(nutrient), .text(nutrient)])
            try db.run("""
            INSERT INTO nutrition_value (food_ref, nutrient_id, basis, amount, qualifier, confidence,
                                         source_value, source_nutrient_id, source_unit, licence_group)
            VALUES (?, ?, 'per_100g', ?, 'measured', NULL, ?, ?, 'g', 'A');
            """, [.text(food.description), .text(nutrient), .real(amount), .text("\(amount)"), .text(nutrient)])
        }
    }
}
