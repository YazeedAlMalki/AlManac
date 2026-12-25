import Foundation

/// Draws the body figure: a stack of rings for the torso and for each limb,
/// every measured ring scaled until a tape around it reads the wanted size.
public enum FigureMeshBuilder {

    /// Neck to crotch, as one surface.
    public static func torso(_ shape: FigureShape) -> FigureMesh {
        let cm = shape.circumferencesCm
        guard let neck = cm[.neck], let shoulders = cm[.shoulders], let chest = cm[.chest],
              let waist = cm[.waist], let hips = cm[.hips] else { return FigureMesh() }
        // A waist that is large for the hips is a belly: it grows forwards
        // and gets rounder, while the back stays where it is.
        let belly = waist / hips - 0.9
        let waistDepth = min(max(0.70 + 0.35 * belly, 0.62), 0.85)
        let waistFront = min(max(0.50 + 0.60 * belly, 0.44), 0.68)
        return loft([
            RingKey(y: 0.890, cm: neck * 0.98, depth: 1.00, z: 0.004),
            RingKey(y: 0.868, cm: neck, part: .neck, depth: 1.00),
            RingKey(y: 0.845, cm: neck * 1.16, depth: 0.85, z: -0.004),
            // The tape goes around the arms here, so this ring already holds
            // their tops; the arms start inside it.
            RingKey(y: 0.785, cm: shoulders, part: .shoulders, depth: 0.46, square: 2.3, z: -0.010),
            RingKey(y: 0.720, cm: chest, part: .chest, depth: 0.70, square: 2.4),
            RingKey(y: 0.610, cm: waist, part: .waist, depth: waistDepth, front: waistFront, square: 2.3, z: 0.006),
            RingKey(y: 0.515, cm: hips, part: .hips, depth: 0.72, front: 0.46, square: 2.3, z: -0.004),
            RingKey(y: 0.468, cm: hips * 0.80, depth: 0.62, front: 0.48, z: -0.004),
            RingKey(y: 0.452, cm: hips * 0.40, depth: 0.70, z: -0.004)
        ], heightCm: shape.heightCm)
    }

    /// Left arm, right arm, left leg, right leg.
    public static func limbs(_ shape: FigureShape) -> [FigureMesh] {
        let cm = shape.circumferencesCm
        guard let arm = cm[.arm], let forearm = cm[.forearm],
              let thigh = cm[.thigh], let calf = cm[.calf] else { return [] }
        let feet = shape.heightCm / 175
        // Held away from the sides far enough to clear a 115 cm waist, so the
        // arms never have to move when the waist changes.
        let left = loft([
            RingKey(y: 0.800, cm: arm * 0.45, x: 0.104, z: -0.006),
            RingKey(y: 0.785, cm: arm * 1.05, x: 0.106, z: -0.006),
            RingKey(y: 0.758, cm: arm * 1.10, x: 0.111, z: -0.006),
            RingKey(y: 0.700, cm: arm, part: .arm, depth: 1.08, x: 0.127, z: -0.006),
            RingKey(y: 0.635, cm: forearm * 0.96, x: 0.145, z: -0.006),
            RingKey(y: 0.598, cm: forearm, part: .forearm, depth: 1.05, x: 0.152, z: -0.003),
            RingKey(y: 0.495, cm: forearm * 0.62, depth: 1.30, x: 0.168, z: 0.008),
            RingKey(y: 0.455, cm: forearm * 0.78, depth: 2.10, x: 0.173, z: 0.012),
            RingKey(y: 0.410, cm: forearm * 0.68, depth: 2.30, x: 0.177, z: 0.015),
            RingKey(y: 0.383, cm: forearm * 0.46, depth: 2.20, x: 0.179, z: 0.017),
            RingKey(y: 0.374, cm: forearm * 0.20, depth: 2.00, x: 0.180, z: 0.018)
        ], heightCm: shape.heightCm)
        let leg = loft([
            RingKey(y: 0.520, cm: thigh * 0.70, x: 0.053, z: -0.004),
            RingKey(y: 0.490, cm: thigh, x: 0.053, z: -0.004),
            RingKey(y: 0.445, cm: thigh, part: .thigh, depth: 1.05, x: 0.054, z: -0.002),
            RingKey(y: 0.360, cm: thigh * 0.86, depth: 1.05, x: 0.055),
            RingKey(y: 0.285, cm: calf, depth: 1.05, x: 0.056),
            RingKey(y: 0.255, cm: calf * 0.92, depth: 1.05, x: 0.056, z: -0.003),
            RingKey(y: 0.205, cm: calf, part: .calf, depth: 1.05, front: 0.46, x: 0.057, z: -0.006),
            RingKey(y: 0.110, cm: calf * 0.64, depth: 1.10, x: 0.058, z: -0.008),
            RingKey(y: 0.050, cm: calf * 0.62, depth: 1.30, front: 0.52, x: 0.058, z: -0.008),
            RingKey(y: 0.030, cm: 44 * feet, depth: 2.20, front: 0.70, x: 0.059, z: -0.006),
            RingKey(y: 0.012, cm: 59 * feet, depth: 2.60, front: 0.73, x: 0.060, z: -0.004),
            RingKey(y: 0.000, cm: 57 * feet, depth: 2.60, front: 0.73, x: 0.060, z: -0.004)
        ], heightCm: shape.heightCm)
        return [left, left.mirrored(), leg, leg.mirrored()]
    }

    /// One ring the surface has to pass through. Lengths are shares of body
    /// height, except `cm`, which is the tape reading.
    private struct RingKey {
        var y: Double
        var cm: Double
        var part: FigurePart?
        /// Front-to-back size as a share of side-to-side size.
        var depth = 1.0
        /// How much of the depth is in front of the ring's widest line.
        var front = 0.5
        /// 2 is an oval; higher is squarer. Never below 1, so a ring never
        /// curves inwards and its tape reading is its own length.
        var square = 2.0
        var x = 0.0
        var z = 0.0
    }

    /// Joins the keys, top to bottom, with rings in between, and closes both
    /// ends with a flat cut.
    private static func loft(_ keys: [RingKey], heightCm: Double) -> FigureMesh {
        let height = heightCm / 100
        func curve(_ value: (RingKey) -> Double) -> MonotoneCurve {
            // Measured down from the top, because the curve wants rising x.
            MonotoneCurve(x: keys.map { -$0.y }, y: keys.map(value))
        }
        let cm = curve(\.cm), depth = curve(\.depth), front = curve(\.front)
        let square = curve(\.square), x = curve(\.x), z = curve(\.z)

        var mesh = FigureMesh()
        func addRing(y: Double, part: FigurePart?) {
            let at = -y, step = 0.0005
            // A tape is held square to a limb, so the ring leans with it.
            let lean = atan((x.value(at: at + step) - x.value(at: at - step)) / (2 * step))
            let outline = outline(depth: depth.value(at: at), front: front.value(at: at), square: square.value(at: at))
            let length = outline.indices.reduce(0) { $0 + distance(outline[$1], outline[($1 + 1) % outline.count]) }
            let scale = cm.value(at: at) / 100 / length
            mesh.rings.append(.init(start: mesh.positions.count, part: part))
            for p in outline {
                mesh.positions.append(SIMD3<Float>(SIMD3(
                    x.value(at: at) * height + p.x * scale * cos(lean),
                    y * height + p.x * scale * sin(lean),
                    z.value(at: at) * height + p.y * scale)))
            }
        }
        for (key, next) in zip(keys, keys.dropFirst()) {
            addRing(y: key.y, part: key.part)
            let steps = max(4, Int(((key.y - next.y) / 0.006).rounded(.up)))
            for i in 1..<steps {
                addRing(y: key.y + (next.y - key.y) * Double(i) / Double(steps), part: nil)
            }
        }
        if let last = keys.last { addRing(y: last.y, part: last.part) }
        mesh.closeSurface()
        return mesh
    }

    /// A rounded oval one unit wide each way from its centre.
    private static func outline(depth: Double, front: Double, square: Double) -> [SIMD2<Double>] {
        func rounded(_ value: Double) -> Double {
            let size = pow(abs(value), 2 / square)
            return value < 0 ? -size : size
        }
        return (0..<FigureMesh.pointsPerRing).map { i in
            let angle = 2 * Double.pi * Double(i) / Double(FigureMesh.pointsPerRing)
            let across = rounded(cos(angle)), along = rounded(sin(angle))
            return SIMD2(across, along * 2 * depth * (along > 0 ? front : 1 - front))
        }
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

    /// `x` must rise from one point to the next.
    init(x: [Double], y: [Double]) {
        self.x = x
        self.y = y
        let widths = zip(x.dropFirst(), x).map(-)
        let rises = zip(zip(y.dropFirst(), y).map(-), widths).map(/)
        slope = x.indices.map { i in
            guard i > 0, i < x.count - 1 else { return i == 0 ? rises.first ?? 0 : rises.last ?? 0 }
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
