import Foundation

/// A part of the body figure whose size is a tape measurement.
public enum FigurePart: String, CaseIterable, Sendable {
    case neck, shoulders, chest, waist, hips, arm, forearm, thigh, calf
}

/// Everything the body figure is drawn from.
public struct FigureShape: Sendable, Equatable {
    public var heightCm: Double
    public var circumferencesCm: [FigurePart: Double]

    public init(heightCm: Double, circumferencesCm: [FigurePart: Double]) {
        self.heightCm = heightCm
        self.circumferencesCm = circumferencesCm
    }

    /// The waist and chest test's body. Every other size is a made-up,
    /// average-looking male value, not taken from any survey.
    public static func testBody(waistCm: Double, chestCm: Double) -> FigureShape {
        FigureShape(heightCm: 175, circumferencesCm: [
            .neck: 38, .shoulders: 116, .chest: chestCm, .waist: waistCm, .hips: 99,
            .arm: 33, .forearm: 28, .thigh: 57, .calf: 38
        ])
    }
}
