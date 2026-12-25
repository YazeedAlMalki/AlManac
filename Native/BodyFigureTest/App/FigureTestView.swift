import SwiftUI

struct FigureTestView: View {
    private enum Moment: String, CaseIterable { case before = "Before", now = "Now" }
    private struct Sizes: Equatable { var waist: Double, chest: Double }

    @State private var moment = Moment.now
    @State private var before = Sizes(waist: 96, chest: 102)
    @State private var now: Sizes
    @State private var angle: Double
    @State private var angleAtDragStart: Double?
    @State private var redraws: [Double] = []

    /// `-waist 90 -chest 100 -angle 90` at launch, so a screenshot can be
    /// taken again exactly. Nothing is ever saved.
    init() {
        let given = UserDefaults.standard
        func number(_ key: String, _ fallback: Double) -> Double {
            given.object(forKey: key) == nil ? fallback : given.double(forKey: key)
        }
        _now = State(initialValue: Sizes(waist: number("waist", 90), chest: number("chest", 100)))
        _angle = State(initialValue: number("angle", 0))
    }

    private var shown: Binding<Sizes> { moment == .before ? $before : $now }

    var body: some View {
        VStack(spacing: 12) {
            Text("This figure is an estimate, not an accurate picture of your body.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            FigureSceneView(
                shape: .testBody(waistCm: shown.wrappedValue.waist, chestCm: shown.wrappedValue.chest),
                angle: angle,
                onRedraw: { redraws = (redraws + [$0]).suffix(30) })
                .gesture(DragGesture()
                    .onChanged { drag in
                        let start = angleAtDragStart ?? angle
                        angleAtDragStart = start
                        angle = start + drag.translation.width * 0.6
                    }
                    .onEnded { _ in angleAtDragStart = nil })
                .accessibilityLabel("Body figure")

            HStack {
                Button("Front") { angle = 0 }
                Button("Side") { angle = 90 }
                Button("Back") { angle = 180 }
            }
            .buttonStyle(.bordered)

            Picker("Which body", selection: $moment) {
                ForEach(Moment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            size("Waist", shown.waist, in: 65...125)
            size("Chest", shown.chest, in: 80...130)

            Text("Before to Now: Waist \(change(now.waist - before.waist)) · Chest \(change(now.chest - before.chest))")
                .font(.footnote.monospacedDigit())
            Text("Redraw: \(medianRedraw) ms")
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .background(Color(red: 0xFC / 255, green: 0xFC / 255, blue: 0xFA / 255).opacity(colorScheme == .dark ? 0 : 1))
        .background(Color(red: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255).opacity(colorScheme == .dark ? 1 : 0))
    }

    @Environment(\.colorScheme) private var colorScheme

    private func size(_ name: String, _ value: Binding<Double>, in range: ClosedRange<Double>) -> some View {
        HStack {
            Text(name).frame(width: 52, alignment: .leading)
            Slider(value: value, in: range, step: 0.5) { Text(name) }
            Text("\(value.wrappedValue, specifier: "%.1f") cm")
                .monospacedDigit()
                .frame(width: 80, alignment: .trailing)
        }
    }

    private func change(_ cm: Double) -> String {
        let size = String(format: "%.1f cm", abs(cm))
        return cm == 0 ? size : (cm < 0 ? "−" : "+") + size
    }

    private var medianRedraw: String {
        guard !redraws.isEmpty else { return "–" }
        return String(format: "%.1f", redraws.sorted()[redraws.count / 2])
    }
}
