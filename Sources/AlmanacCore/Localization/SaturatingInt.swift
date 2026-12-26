import Foundation

public extension Int {
    /// The whole part of `value`, or the nearest `Int` when it does not fit.
    ///
    /// `Int(value)` stops the process for anything past `Int.max` and for
    /// infinity or NaN. A number on screen can come from another app through
    /// Health, from a restored backup or from a typed amount, and one absurd
    /// figure must not close the app every time its screen opens. Use this for
    /// any `Double` that was stored or typed. NaN becomes 0. (Audit finding S-22.)
    init(saturating value: Double) {
        if let whole = Int(exactly: value.rounded(.towardZero)) {
            self = whole
        } else {
            self = value.isNaN ? 0 : (value < 0 ? .min : .max)
        }
    }
}
