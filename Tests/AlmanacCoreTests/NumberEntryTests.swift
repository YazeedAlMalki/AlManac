import Testing
@testable import AlmanacCore

@Suite("A number field with − and +")
struct NumberEntryTests {
    private let height = NumberEntry(50...250, step: 1, start: 170)
    private let sets = NumberEntry(1...20, step: 1, start: 3, whole: true)

    @Test("An empty field starts at the starting value, whichever button is pressed")
    func empty() {
        #expect(height.stepped("", by: 1) == "170")
        #expect(height.stepped("  ", by: -1) == "170")
    }

    @Test("A press moves by one step and keeps the decimals that were typed")
    func stepping() {
        #expect(height.stepped("175", by: 1) == "176")
        #expect(height.stepped("175.5", by: -1) == "174.5")
        #expect(NumberEntry(25...350, step: 0.1, start: 70).stepped("70.2", by: 1) == "70.3")
        #expect(height.stepped("١٧٥", by: 1) == "176")
    }

    @Test("A press never leaves the limits, and brings a value outside them back")
    func limits() {
        #expect(height.stepped("250", by: 1) == "250")
        #expect(height.stepped("249.5", by: 1) == "250")
        #expect(height.stepped("50", by: -1) == "50")
        #expect(height.stepped("1750", by: 1) == "250")
        #expect(height.stepped("1750", by: -1) == "250")
        #expect(height.stepped("17", by: -1) == "50")
    }

    @Test("A press does not replace text that is not a number")
    func textIsLeftAlone() {
        #expect(height.stepped("tall", by: 1) == "tall")
    }

    @Test("A blank field has no value and no problem")
    func blank() {
        #expect(height.value(of: " ") == nil)
        #expect(height.problem(with: " ") == nil)
    }

    @Test("What is wrong is named, and gives no value")
    func problems() {
        #expect(height.problem(with: "1.75m") == .notANumber)
        #expect(height.problem(with: "1750") == .outside)
        #expect(height.problem(with: "175") == nil)
        #expect(height.value(of: "1750") == nil)
        #expect(height.value(of: "175") == 175)
        #expect(sets.problem(with: "2.5") == .notWhole)
        #expect(sets.value(of: "٤") == 4)
    }

    @Test("A decimal comma is read, a thousands comma is refused rather than guessed")
    func commas() {
        #expect(NumberEntry.parse("72,5") == 72.5)
        #expect(NumberEntry.parse("1,000") == nil)
        #expect(NumberEntry.parse("1,2,3") == nil)
        #expect(NumberEntry.parse("1.5,2") == nil)
    }

    @Test("The last reading is where an empty field starts, kept inside the limits")
    func startingAtAReading() {
        #expect(height.starting(at: 181.4).stepped("", by: 1) == "181.4")
        #expect(height.starting(at: 900).stepped("", by: 1) == "250")
        #expect(height.starting(at: nil).stepped("", by: 1) == "170")
        #expect(height.starting(at: 181.4532).stepped("", by: 1) == "181.5")
    }

    @Test("Up from a lower limit smaller than one step goes to one step, not one past it")
    func upFromTheFloor() {
        let drink = NumberEntry(1...10_000, step: 50, start: 250)
        #expect(drink.stepped("30", by: -1) == "1")
        #expect(drink.stepped("1", by: 1) == "50")
        #expect(drink.stepped("30", by: 1) == "80")
    }

    @Test("What was done can be zero where what is planned cannot")
    func zero() {
        #expect(NumberEntry.sets.problem(with: "0") == .outside)
        #expect(NumberEntry.sets.allowingZero.value(of: "0") == 0)
        #expect(NumberEntry.sets.allowingZero.problem(with: "1.5") == .notWhole)
        #expect(NumberEntry.sets.allowingZero.start == NumberEntry.sets.start)
    }

    @Test("A dose moves by an amount that suits its unit")
    func doses() {
        #expect(NumberEntry.dose(unit: "mg").stepped("500", by: 1) == "550")
        #expect(NumberEntry.dose(unit: "g").stepped("5", by: 1) == "6")
        #expect(NumberEntry.dose(unit: "tablet").stepped("", by: 1) == "1")
        #expect(NumberEntry.dose(unit: "tablet").value(of: "0.5") == 0.5)
        #expect(NumberEntry.dose(unit: "mg").value(of: "0.025") == 0.025)
        #expect(NumberEntry.dose(unit: "tablet").problem(with: "500") == .outside)
        #expect(NumberEntry.dose(unit: "mg").problem(with: "0") == .outside)
    }

    @Test("A stored value is written whole, so opening an editor and saving changes nothing")
    func storedText() {
        #expect(NumberEntry.text(22.25) == "22.25")
        #expect(NumberEntry.text(0.025) == "0.025")
        #expect(NumberEntry.text(175) == "175")
        #expect(NumberEntry.text(0) == "0")
    }

    @Test("Every shared rule starts inside its own limits and moves by a real step")
    func sharedRules() {
        let rules = [NumberEntry.height, .weight, .calories, .grams, .milliliters, .sets, .reps, .rounds, .load, .seconds,
                     .meters, .heartRate, .caffeine]
            + BodyMetric.allCases.map(\.entry) + VitalsMetric.allCases.map(\.entry)
            + BodyMeasurementType.allCases.map(\.entry)
            + ["mg", "g", "ml", "tablet", "capsule", "scoop", "IU"].map(NumberEntry.dose(unit:))
        for rule in rules {
            #expect(rule.range.contains(rule.start))
            #expect(rule.step > 0 && rule.step < rule.range.upperBound - rule.range.lowerBound)
        }
    }

    @Test("A body part and a vital keep the limits their stores already check")
    func sameLimitsAsTheStores() {
        for type in BodyMeasurementType.allCases { #expect(type.entry.range == type.plausibleRange) }
        for metric in VitalsMetric.allCases { #expect(metric.entry.range == metric.plausibleRange) }
    }
}
