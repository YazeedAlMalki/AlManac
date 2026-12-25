import SwiftUI

/// Throwaway. It answers one question for the owner: does a body drawn in code
/// look believable when the waist and chest change? Deleted once he has judged
/// it (docs/superpowers/plans/2026-12-25-body-figure.md).
@main
struct BodyFigureTestApp: App {
    var body: some Scene {
        WindowGroup { FigureTestView() }
    }
}
