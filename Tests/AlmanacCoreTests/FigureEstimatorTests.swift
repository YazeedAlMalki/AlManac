import Foundation
import Testing
@testable import AlmanacCore

@Suite("Body figure estimates")
struct FigureEstimatorTests {
    private func estimate(_ part: BodyMeasurementType, _ sex: BiologicalSex, _ height: Double?, _ weight: Double?, _ type: BodyType = .average) -> Double? {
        FigureEstimator.estimate(part, sex: sex, heightCm: height, weightKg: weight, bodyType: type)
    }

    @Test("The survey's average man and woman get the survey's average sizes")
    func averageMatchesTheFit() throws {
        let order: [BodyMeasurementType] = [.neck, .shoulders, .chest, .waist, .hips, .arm, .forearm, .thigh, .calf]
        let men = [39.8, 117.9, 105.9, 94.1, 102.0, 35.8, 31.0, 62.5, 39.2]
        let women = [33.0, 102.8, 94.7, 86.1, 102.1, 30.6, 26.4, 61.6, 37.3]
        for (i, part) in order.enumerated() {
            #expect(abs(try #require(estimate(part, .male, 175.6, 85.5)) - men[i]) < 0.15, "\(part)")
            #expect(abs(try #require(estimate(part, .female, 162.8, 67.8)) - women[i]) < 0.15, "\(part)")
        }
    }

    @Test("Someone heavier at the same height is never estimated thinner")
    func heavierIsNeverThinner() throws {
        for sex in [BiologicalSex.male, .female] {
            for type in BodyType.allCases {
                for part in BodyMeasurementType.allCases {
                    let sizes = try stride(from: 40.0, through: 200, by: 10).map { try #require(estimate(part, sex, 170, $0, type)) }
                    #expect(sizes == sizes.sorted())
                }
            }
        }
    }

    @Test("At the same height and weight, muscular has a smaller waist and larger arms; much higher body fat a larger waist")
    func bodyTypesShiftTheRightParts() throws {
        for sex in [BiologicalSex.male, .female] {
            func size(_ part: BodyMeasurementType, _ type: BodyType) throws -> Double { try #require(estimate(part, sex, 170, 75, type)) }
            #expect(try size(.waist, .muscular) < size(.waist, .average))
            #expect(try size(.arm, .muscular) > size(.arm, .average))
            #expect(try size(.arm, .skinnyFat) < size(.arm, .average))
            #expect(try size(.waist, .muchHigherBodyFat) > size(.waist, .higherBodyFat))
        }
    }

    @Test("Extreme heights and weights stay within the sizes a person can log")
    func extremeInputsStayInRange() throws {
        for part in BodyMeasurementType.allCases {
            for (height, weight) in [(120.0, 25.0), (120, 300), (230, 30), (230, 400)] {
                #expect(part.plausibleRange.contains(try #require(estimate(part, .male, height, weight, .muchHigherBodyFat))))
            }
        }
    }

    @Test("No height, no weight or no figure shape: no estimate")
    func missingInputsGiveNil() {
        #expect(estimate(.waist, .male, nil, 80) == nil)
        #expect(estimate(.waist, .male, 175, nil) == nil)
        #expect(estimate(.waist, .male, 175, 0) == nil)
        #expect(estimate(.waist, .notSet, 175, 80) == nil)
        #expect(estimate(.waist, .other, 175, 80) == nil)
    }

    @Test("Every body type can be drawn at the sizes it is estimated at", arguments: [BiologicalSex.male, .female], BodyType.allCases)
    func everyBodyTypeCoversTheSizesItIsEstimatedAt(sex: BiologicalSex, type: BodyType) throws {
        let body = try FigureBody(sex: sex, bodyType: type)
        for height in [150.0, 175, 195] {
            for bmi in [18.5, 25, 40] {
                let weight = bmi * height * height / 10_000
                let sizes = Dictionary(uniqueKeysWithValues: BodyMeasurementType.allCases.map {
                    (FigurePart($0), estimate($0, sex, height, weight, type)!)
                })
                #expect(body.mesh(sizes, heightCm: height) != nil, "\(height) cm \(bmi)")
            }
        }
    }
}
