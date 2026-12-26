import Foundation

/// Sizes for the parts a person has not measured, so the figure can be drawn.
/// These are guesses, and are always shown as estimates.
///
/// `tools/body-figure/fit_ansur.py` works the numbers out from the US Army's
/// ANSUR II survey (2012: 4,082 men and 1,986 women). It measured soldiers, so
/// it does not stand for everyone. Its arm and forearm were measured flexed.
public enum FigureEstimator {
    private struct Fit {
        let start: Double, perCm: Double, perKg: Double, spread: Double

        init(_ start: Double, _ perCm: Double, _ perKg: Double, spread: Double) {
            (self.start, self.perCm, self.perKg, self.spread) = (start, perCm, perKg, spread)
        }
    }

    /// Nil when height or weight is missing, or the sex has no figure shape.
    public static func estimate(_ part: BodyMeasurementType, sex: BiologicalSex, heightCm: Double?, weightKg: Double?,
                                bodyType: BodyType) -> Double? {
        guard let heightCm, let weightKg, heightCm > 0, weightKg > 0,
              let fit = sex == .male ? male[part] : sex == .female ? female[part] : nil else { return nil }
        let cm = fit.start + fit.perCm * heightCm + fit.perKg * weightKg + shift(part, bodyType) * fit.spread
        return min(max(cm, part.plausibleRange.lowerBound), part.plausibleRange.upperBound)
    }

    /// How far a body type is from the average person of the same height and
    /// weight, in spreads (standard deviations). Chosen by eye, not measured.
    private static func shift(_ part: BodyMeasurementType, _ type: BodyType) -> Double {
        let shifts: (waist: Double, hipsThigh: Double, chestShoulders: Double, limbs: Double, neck: Double)
        switch type {
        case .lean: shifts = (-0.7, -0.3, 0, 0, -0.2)
        case .average: shifts = (0, 0, 0, 0, 0)
        case .muscular: shifts = (-0.7, 0, 0.8, 1.0, 0.6)
        case .skinnyFat: shifts = (0.7, 0, -0.6, -0.8, -0.3)
        case .higherBodyFat: shifts = (0.8, 0.4, 0, -0.2, 0.2)
        case .muchHigherBodyFat: shifts = (1.5, 0.8, 0.3, 0, 0.5)
        }
        switch part {
        case .waist: return shifts.waist
        case .hips, .thigh: return shifts.hipsThigh
        case .chest, .shoulders: return shifts.chestShoulders
        case .arm, .forearm, .calf: return shifts.limbs
        case .neck: return shifts.neck
        }
    }

    private static let male: [BodyMeasurementType: Fit] = [
        .neck: .init(40.776, -0.08508, 0.16290, spread: 1.49),
        .shoulders: .init(87.738, -0.01708, 0.38727, spread: 3.27),
        .chest: .init(103.643, -0.29094, 0.62349, spread: 3.23),
        .waist: .init(102.491, -0.43577, 0.79624, spread: 4.40),
        .hips: .init(80.841, -0.14014, 0.53462, spread: 2.63),
        .arm: .init(38.030, -0.12234, 0.22531, spread: 1.88),
        .forearm: .init(25.274, -0.03150, 0.13172, spread: 1.29),
        .thigh: .init(59.474, -0.18359, 0.41254, spread: 2.26),
        .calf: .init(35.096, -0.06845, 0.18884, spread: 1.61)
    ]

    private static let female: [BodyMeasurementType: Fit] = [
        .neck: .init(30.582, -0.04685, 0.14799, spread: 1.22),
        .shoulders: .init(69.095, 0.04750, 0.38356, spread: 2.97),
        .chest: .init(99.034, -0.32916, 0.72692, spread: 4.26),
        .waist: .init(101.412, -0.47172, 0.90758, spread: 4.85),
        .hips: .init(84.689, -0.17841, 0.68609, spread: 2.95),
        .arm: .init(34.141, -0.13988, 0.28331, spread: 1.40),
        .forearm: .init(21.588, -0.03185, 0.14768, spread: 1.05),
        .thigh: .init(58.401, -0.19423, 0.51423, spread: 2.28),
        .calf: .init(30.585, -0.05141, 0.22304, spread: 1.70)
    ]
}
