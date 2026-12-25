import Foundation

/// Draws the body figure: a stack of rings for the torso and for each limb.
///
/// The rings come from one smooth template body, stretched so that a tape
/// around every measured ring reads the wanted size. Between two measured
/// rings the size follows one curve that never passes either of them, so no
/// bulge is drawn that nobody measured. Hands, feet and the cut ends keep the
/// template's proportions.
public enum FigureMeshBuilder {

    /// Neck to crotch, as one surface.
    public static func torso(_ shape: FigureShape) -> FigureMesh {
        guard let waist = shape.circumferencesCm[.waist], let hips = shape.circumferencesCm[.hips] else { return FigureMesh() }
        return loft([
            Ring(y: 0.890, side: 5.9, front: 6.7, back: 5.2),
            Ring(y: 0.868, side: 6.05, front: 6.3, back: 5.8, part: .neck),
            Ring(y: 0.846, side: 7.6, front: 6.4, back: 7.3),
            Ring(y: 0.822, side: 14.6, front: 7.8, back: 9.2, square: 2.1),
            Ring(y: 0.803, side: 20.9, front: 9.2, back: 10.6, square: 2.2),
            // The tape goes around the arms here, so this ring already holds
            // their tops; the arms start inside it.
            Ring(y: 0.785, side: 23.2, front: 10.6, back: 11.6, square: 2.35, part: .shoulders),
            Ring(y: 0.760, side: 22.4, front: 12.0, back: 12.3, square: 2.45),
            Ring(y: 0.738, side: 20.4, front: 13.0, back: 12.7, square: 2.45),
            Ring(y: 0.715, side: 18.5, front: 13.6, back: 12.7, square: 2.4, part: .chest),
            Ring(y: 0.665, side: 17.5, front: 12.8, back: 11.8, square: 2.35),
            Ring(y: 0.610, side: 16.6, front: 12.3, back: 10.7, square: 2.3, part: .waist),
            Ring(y: 0.565, side: 17.3, front: 12.3, back: 11.8, square: 2.3),
            Ring(y: 0.515, side: 18.3, front: 11.8, back: 14.1, square: 2.3, part: .hips),
            Ring(y: 0.487, side: 17.3, front: 10.4, back: 13.2, square: 2.2),
            Ring(y: 0.465, side: 12.0, front: 7.0, back: 8.5),
            Ring(y: 0.454, side: 6.0, front: 4.0, back: 4.5)
        ], shape: shape, belly: waist / hips - 90.0 / 99)
    }

    /// Left arm, right arm, left leg, right leg.
    public static func limbs(_ shape: FigureShape) -> [FigureMesh] {
        // Held away from the sides far enough to clear a 115 cm waist, so the
        // arms never have to move when the waist changes.
        let arm = loft([
            Ring(y: 0.800, side: 2.6, front: 2.6, back: 2.6, x: 0.103, z: -0.008),
            Ring(y: 0.785, side: 4.8, front: 4.9, back: 4.9, x: 0.104, z: -0.008),
            Ring(y: 0.758, side: 5.7, front: 6.0, back: 6.0, x: 0.110, z: -0.008),
            Ring(y: 0.700, side: 5.05, front: 5.45, back: 5.45, x: 0.126, z: -0.007, part: .arm),
            Ring(y: 0.635, side: 4.15, front: 4.35, back: 4.35, x: 0.144, z: -0.006),
            Ring(y: 0.598, side: 4.35, front: 4.55, back: 4.55, x: 0.152, z: -0.003, part: .forearm),
            Ring(y: 0.550, side: 3.7, front: 4.0, back: 4.0, x: 0.160, z: 0.003),
            Ring(y: 0.495, side: 2.4, front: 3.1, back: 3.1, x: 0.167, z: 0.008),
            Ring(y: 0.455, side: 2.1, front: 4.3, back: 4.3, x: 0.172, z: 0.012),
            Ring(y: 0.410, side: 1.75, front: 4.0, back: 4.0, x: 0.176, z: 0.015),
            Ring(y: 0.386, side: 1.35, front: 3.0, back: 3.0, x: 0.178, z: 0.017),
            Ring(y: 0.376, side: 0.95, front: 2.0, back: 2.0, x: 0.179, z: 0.018),
            Ring(y: 0.372, side: 0.4, front: 0.8, back: 0.8, x: 0.179, z: 0.018)
        ], shape: shape)
        let leg = loft([
            Ring(y: 0.537, side: 7.0, front: 7.6, back: 7.6, x: 0.052, z: -0.004),
            Ring(y: 0.505, side: 8.5, front: 9.7, back: 9.9, x: 0.053, z: -0.004),
            Ring(y: 0.445, side: 8.75, front: 9.4, back: 9.4, x: 0.054, z: -0.003, part: .thigh),
            Ring(y: 0.365, side: 7.5, front: 8.1, back: 7.9, x: 0.055, z: -0.001),
            Ring(y: 0.320, side: 6.35, front: 6.9, back: 6.5, x: 0.0555),
            Ring(y: 0.285, side: 5.8, front: 6.3, back: 6.0, x: 0.056, z: -0.001, share: 0.93),
            Ring(y: 0.250, side: 5.6, front: 5.6, back: 6.2, x: 0.056, z: -0.004),
            Ring(y: 0.205, side: 5.85, front: 5.5, back: 6.7, x: 0.057, z: -0.006, part: .calf),
            Ring(y: 0.150, side: 5.0, front: 4.8, back: 5.6, x: 0.0575, z: -0.008),
            Ring(y: 0.095, side: 3.6, front: 3.9, back: 4.1, x: 0.058, z: -0.009),
            Ring(y: 0.055, side: 3.4, front: 4.8, back: 4.5, square: 2.1, x: 0.058, z: -0.009),
            Ring(y: 0.033, side: 4.1, front: 11.5, back: 5.2, square: 2.3, x: 0.059, z: -0.008),
            Ring(y: 0.013, side: 4.8, front: 17.6, back: 5.9, square: 2.6, x: 0.060, z: -0.006),
            Ring(y: 0.000, side: 4.7, front: 17.4, back: 5.8, square: 2.6, x: 0.060, z: -0.006)
        ], shape: shape)
        return [arm, arm.mirrored(), leg, leg.mirrored()]
    }

    /// One ring of the template body. `side`, `front` and `back` are how far
    /// it reaches from its centre, in centimetres on a 175 cm body; `y`, `x`
    /// and `z` place the centre, as shares of body height.
    private struct Ring {
        var y: Double
        var side: Double, front: Double, back: Double
        /// 2 is an oval; higher is squarer. Never below 1, so a ring never
        /// curves inwards and its tape reading is its own length.
        var square = 2.0
        var x = 0.0, z = 0.0
        var part: FigurePart?
        /// For a ring between two measured ones: how much of the change from
        /// the one above to the one below has happened by here.
        var share: Double?
    }

    /// Joins the template rings, top to bottom, with more rings in between,
    /// and closes both ends with a flat cut.
    ///
    /// `belly` is how much larger the waist is for the hips than the
    /// template's. A waist grows forwards and hardly at all backwards, so it
    /// moves depth from the back to the front between the chest and the hips.
    private static func loft(_ template: [Ring], shape: FigureShape, belly: Double = 0) -> FigureMesh {
        let height = shape.heightCm / 100
        // Measured down from the top, because the curves want rising x.
        let down = template.map { -$0.y }
        func smooth(_ value: (Ring) -> Double) -> SmoothCurve { SmoothCurve(x: down, y: template.map(value)) }
        let side = smooth(\.side), front = smooth(\.front), back = smooth(\.back)
        let square = smooth(\.square), x = smooth(\.x), z = smooth(\.z)

        func outline(at position: Double) -> [SIMD2<Double>] {
            let shift = belly * bellyShare(atHeight: -position)
            return oval(side: side.value(at: position), front: front.value(at: position) * (1 + 0.9 * shift),
                        back: back.value(at: position) * (1 - 0.7 * shift), square: square.value(at: position))
        }
        let measured = template.compactMap { ring in
            ring.part.flatMap { shape.circumferencesCm[$0] }.map { (down: -ring.y, cm: $0) }
        }
        guard let first = measured.first, let last = measured.last else { return FigureMesh() }
        // Beyond the measured rings the template is only scaled.
        let above = first.cm / length(outline(at: first.down)), below = last.cm / length(outline(at: last.down))
        func slope(at position: Double, _ scale: Double) -> Double {
            (length(outline(at: position + 0.0005)) - length(outline(at: position - 0.0005))) / 0.001 * scale
        }
        let shares = template.compactMap { ring -> (down: Double, cm: Double)? in
            guard let share = ring.share, let next = measured.firstIndex(where: { $0.down > -ring.y }), next > 0
            else { return nil }
            return (-ring.y, measured[next - 1].cm + share * (measured[next].cm - measured[next - 1].cm))
        }
        let sizes = (measured + shares).sorted { $0.down < $1.down }
        // Meeting the scaled ends at the same slope leaves no crease there.
        let between = MonotoneCurve(x: sizes.map(\.down), y: sizes.map(\.cm),
                                    ends: (slope(at: first.down, above), slope(at: last.down, below)))
        func cm(at position: Double, template: Double) -> Double {
            if position < first.down { return template * above }
            if position > last.down { return template * below }
            return between.value(at: position)
        }

        var mesh = FigureMesh()
        func addRing(at position: Double, part: FigurePart?) {
            let points = outline(at: position), template = length(points)
            let scale = cm(at: position, template: template) / template / 100
            // A tape is held square to a limb, so the ring leans with it.
            let step = 0.0005
            let lean = atan((x.value(at: position + step) - x.value(at: position - step)) / (2 * step))
            mesh.rings.append(.init(start: mesh.positions.count, part: part))
            for p in points {
                mesh.positions.append(SIMD3<Float>(SIMD3(
                    x.value(at: position) * height + p.x * scale * cos(lean),
                    -position * height + p.x * scale * sin(lean),
                    z.value(at: position) * height + p.y * scale)))
            }
        }
        for (ring, next) in zip(template, template.dropFirst()) {
            addRing(at: -ring.y, part: ring.part)
            let steps = max(3, Int(((ring.y - next.y) / 0.006).rounded(.up)))
            for i in 1..<steps {
                addRing(at: -ring.y + (ring.y - next.y) * Double(i) / Double(steps), part: nil)
            }
        }
        if let last = template.last { addRing(at: -last.y, part: last.part) }
        mesh.closeSurface()
        return mesh
    }

    /// 1 at the belly, falling smoothly to nothing at the chest and hip tapes,
    /// so those two rings keep their shape whatever the waist does.
    private static func bellyShare(atHeight y: Double) -> Double {
        let chest = 0.715, belly = 0.605, hips = 0.515
        guard y < chest, y > hips else { return 0 }
        let away = y > belly ? (y - belly) / (chest - belly) : (belly - y) / (belly - hips)
        // Broad on top, so a large belly is round and not pointed.
        return pow(1 - pow(away, 3), 2)
    }

    private static func oval(side: Double, front: Double, back: Double, square: Double) -> [SIMD2<Double>] {
        func rounded(_ value: Double) -> Double {
            let size = pow(abs(value), 2 / square)
            return value < 0 ? -size : size
        }
        return (0..<FigureMesh.pointsPerRing).map { i in
            let angle = 2 * Double.pi * Double(i) / Double(FigureMesh.pointsPerRing)
            let along = rounded(sin(angle))
            return SIMD2(rounded(cos(angle)) * side, along * (along > 0 ? front : back))
        }
    }

    private static func length(_ loop: [SIMD2<Double>]) -> Double {
        loop.indices.reduce(0) { $0 + distance(loop[$1], loop[($1 + 1) % loop.count]) }
    }
}

extension FigureMesh {
    /// Skins the rings, shades them smoothly, and closes the two ends.
    fileprivate mutating func closeSurface() {
        let count = Self.pointsPerRing
        for (upper, lower) in zip(rings, rings.dropFirst()) {
            for i in 0..<count {
                let j = (i + 1) % count
                let a = UInt32(upper.start + i), b = UInt32(upper.start + j)
                let c = UInt32(lower.start + i), d = UInt32(lower.start + j)
                triangles += [a, b, c, b, d, c]
            }
        }
        var sums = [SIMD3<Double>](repeating: .zero, count: positions.count)
        for t in stride(from: 0, to: triangles.count, by: 3) {
            let (a, b, c) = (Int(triangles[t]), Int(triangles[t + 1]), Int(triangles[t + 2]))
            let p = SIMD3<Double>(positions[a])
            let face = cross(SIMD3<Double>(positions[b]) - p, SIMD3<Double>(positions[c]) - p)
            sums[a] += face; sums[b] += face; sums[c] += face
        }
        normals = sums.map { SIMD3<Float>(unit($0)) }
        if let top = rings.first, let bottom = rings.last {
            cut(top, facingUp: true)
            cut(bottom, facingUp: false)
        }
    }

    /// A flat end. Its edge points are copies, so the edge is shaded sharp.
    private mutating func cut(_ ring: Ring, facingUp: Bool) {
        let count = Self.pointsPerRing
        let edge = Array(positions[ring.start..<ring.start + count])
        let centre = edge.reduce(.zero, +) / Float(count)
        let first = SIMD3<Double>(edge[0] - centre), quarter = SIMD3<Double>(edge[count / 4] - centre)
        // Going around a ring runs from +x to +z, which faces down.
        let down = SIMD3<Float>(unit(cross(first, quarter)))
        let start = UInt32(positions.count)
        positions += edge + [centre]
        normals += Array(repeating: facingUp ? -down : down, count: count + 1)
        let middle = start + UInt32(count)
        for i in 0..<count {
            let a = start + UInt32(i), b = start + UInt32((i + 1) % count)
            triangles += facingUp ? [b, a, middle] : [a, b, middle]
        }
    }

    /// The same piece on the other side of the body.
    fileprivate func mirrored() -> FigureMesh {
        var other = self
        let flip = SIMD3<Float>(-1, 1, 1)
        other.positions = positions.map { $0 * flip }
        other.normals = normals.map { $0 * flip }
        for t in stride(from: 0, to: triangles.count, by: 3) { other.triangles.swapAt(t, t + 1) }
        return other
    }
}

/// A smooth curve through the given points that never goes past them
/// (Fritsch–Carlson). An ordinary smooth curve can overshoot, which would draw
/// a bulge nobody measured.
struct MonotoneCurve {
    private let x: [Double], y: [Double], slope: [Double]

    /// `x` must rise from one point to the next. `ends` are the wanted slopes
    /// at the first and last point; they are followed as far as the curve can
    /// without passing its points.
    init(x: [Double], y: [Double], ends: (first: Double, last: Double)) {
        self.x = x
        self.y = y
        let widths = zip(x.dropFirst(), x).map(-)
        let rises = zip(zip(y.dropFirst(), y).map(-), widths).map(/)
        slope = x.indices.map { i in
            guard i > 0, i < x.count - 1 else {
                let rise = (i == 0 ? rises.first : rises.last) ?? 0, wanted = i == 0 ? ends.first : ends.last
                return rise < 0 ? min(max(wanted, 3 * rise), 0) : max(min(wanted, 3 * rise), 0)
            }
            let before = rises[i - 1], after = rises[i]
            guard before * after > 0 else { return 0 }
            let w1 = 2 * widths[i] + widths[i - 1], w2 = widths[i] + 2 * widths[i - 1]
            return (w1 + w2) / (w1 / before + w2 / after)
        }
    }

    func value(at position: Double) -> Double {
        guard position > x[0] else { return y[0] }
        guard position < x[x.count - 1] else { return y[y.count - 1] }
        let next = x.firstIndex { $0 > position }!
        let i = next - 1, width = x[next] - x[i], t = (position - x[i]) / width
        guard t > 0 else { return y[i] }
        let t2 = t * t, t3 = t2 * t
        return (2 * t3 - 3 * t2 + 1) * y[i] + (t3 - 2 * t2 + t) * width * slope[i]
            + (3 * t2 - 2 * t3) * y[next] + (t3 - t2) * width * slope[next]
    }
}

/// The smoothest curve through the given points (a natural cubic spline).
/// Used only for the template body, where the shape is chosen by eye: unlike
/// `MonotoneCurve` it leaves no visible band where two stretches meet, but it
/// may pass slightly beyond a point.
struct SmoothCurve {
    private let x: [Double], y: [Double], bend: [Double]

    /// `x` must rise from one point to the next.
    init(x: [Double], y: [Double]) {
        self.x = x
        self.y = y
        var bend = [Double](repeating: 0, count: x.count)
        var share = bend
        for i in x.indices.dropFirst().dropLast() {
            let before = x[i] - x[i - 1], after = x[i + 1] - x[i]
            let divisor = 2 * (before + after) - before * share[i - 1]
            share[i] = after / divisor
            bend[i] = (6 * ((y[i + 1] - y[i]) / after - (y[i] - y[i - 1]) / before) - before * bend[i - 1]) / divisor
        }
        for i in x.indices.dropFirst().dropLast().reversed() { bend[i] -= share[i] * bend[i + 1] }
        self.bend = bend
    }

    func value(at position: Double) -> Double {
        guard position > x[0] else { return y[0] }
        guard position < x[x.count - 1] else { return y[y.count - 1] }
        let next = x.firstIndex { $0 > position }!
        let i = next - 1, width = x[next] - x[i], t = position - x[i]
        let slope = (y[next] - y[i]) / width - width * (2 * bend[i] + bend[next]) / 6
        return y[i] + t * (slope + t * (bend[i] / 2 + t * (bend[next] - bend[i]) / (6 * width)))
    }
}
