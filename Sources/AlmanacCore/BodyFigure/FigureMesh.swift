import Foundation

/// The body figure as triangles, in metres: y is up, the floor is at 0 and
/// the front faces +z.
public struct FigureMesh: Sendable, Equatable {
    public internal(set) var positions: [SIMD3<Float>] = []
    public internal(set) var normals: [SIMD3<Float>] = []
    public internal(set) var triangles: [UInt32] = []
}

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
