import Foundation

/// One piece of the body figure as triangles, in metres: y is up, the floor is
/// at 0 and the front faces +z.
public struct FigureMesh: Sendable, Equatable {
    public internal(set) var positions: [SIMD3<Float>] = []
    public internal(set) var normals: [SIMD3<Float>] = []
    public internal(set) var triangles: [UInt32] = []

    /// One loop of points around the body. `part` is set where a tape goes.
    struct Ring: Sendable, Equatable {
        var start: Int
        var part: FigurePart?
    }
    static let pointsPerRing = 64
    var rings: [Ring] = []

    /// What a tape around this part of the drawn body would read, or nil when
    /// this piece does not hold the part.
    public func tapeCm(at part: FigurePart) -> Double? {
        rings.first { $0.part == part }.map { tapeCm(around: $0) }
    }

    /// The same reading at every ring from one part to another, in order.
    public func ringTapesCm(from: FigurePart, to: FigurePart) -> [Double] {
        guard let first = rings.firstIndex(where: { $0.part == from }),
              let last = rings.firstIndex(where: { $0.part == to }), first <= last else { return [] }
        return rings[first...last].map { tapeCm(around: $0) }
    }

    func ringPoints(at part: FigurePart) -> [SIMD3<Float>]? {
        rings.first { $0.part == part }.map { Array(positions[$0.start..<$0.start + Self.pointsPerRing]) }
    }

    func normal(at part: FigurePart, point: Int) -> SIMD3<Float>? {
        rings.first { $0.part == part }.map { normals[$0.start + point] }
    }

    /// Measured off the points, not off the numbers the ring was built from,
    /// and around the outside: a tape bridges a hollow, so this walks the
    /// ring's convex hull.
    private func tapeCm(around ring: Ring) -> Double {
        let points = positions[ring.start..<ring.start + Self.pointsPerRing].map(SIMD3<Double>.init)
        let centre = points.reduce(.zero, +) / Double(points.count)
        // The ring is flat but may be tilted: two directions within its plane.
        let u = unit(points[0] - centre)
        let normal = unit(cross(u, points[points.count / 4] - centre))
        let v = cross(normal, u)
        let flat = points.map { p in SIMD2(((p - centre) * u).sum(), ((p - centre) * v).sum()) }
        return convexHullPerimeter(flat) * 100
    }
}

func cross(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> {
    SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}

func unit(_ a: SIMD3<Double>) -> SIMD3<Double> { a / (a * a).sum().squareRoot() }

func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
    ((a - b) * (a - b)).sum().squareRoot()
}

/// Andrew's monotone chain, then the length of the loop it leaves.
func convexHullPerimeter(_ points: [SIMD2<Double>]) -> Double {
    let sorted = points.sorted { $0.x == $1.x ? $0.y < $1.y : $0.x < $1.x }
    func chain(_ points: [SIMD2<Double>]) -> [SIMD2<Double>] {
        var hull: [SIMD2<Double>] = []
        for p in points {
            while hull.count >= 2 {
                let a = hull[hull.count - 2], b = hull[hull.count - 1]
                guard (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x) <= 0 else { break }
                hull.removeLast()
            }
            hull.append(p)
        }
        return hull
    }
    let hull = chain(sorted).dropLast() + chain(sorted.reversed()).dropLast()
    let loop = Array(hull)
    return loop.indices.reduce(0) { $0 + distance(loop[$1], loop[($1 + 1) % loop.count]) }
}
