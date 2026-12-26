import Foundation

/// The sizes the body figure is drawn to.
public struct FigureSizes: Sendable, Equatable {
    public var waistCm: Double, chestCm: Double, hipsCm: Double

    public init(waistCm: Double, chestCm: Double, hipsCm: Double = 95) {
        self.waistCm = waistCm
        self.chestCm = chestCm
        self.hipsCm = hipsCm
    }
}

/// A headless athletic body made from MakeHuman's CC0 shapes, which can be
/// drawn with any waist, chest and hips.
///
/// `Native/BodyFigureTest/Tools/bake_body.py` makes the file. It holds the
/// body and four ways its skin can move (larger waist, smaller waist, chest,
/// hips), each spread over a wide area. Moves are level, so a tape around the
/// body stays level too.
public struct FigureBody: Sendable {
    public struct Damaged: Error {}
    public enum Tape: Int, CaseIterable, Sendable { case waist, chest, hips }

    /// Where a tape crosses the edge between two points.
    private struct Crossing { var a: Int, b: Int, share: Double }

    private let positions: [SIMD3<Float>], triangles: [UInt32]
    private let moves: [[SIMD2<Float>]]
    private let tapes: [[Crossing]]

    public init(data: Data) throws {
        var at = 0
        func word() throws -> UInt32 {
            guard at + 4 <= data.count else { throw Damaged() }
            defer { at += 4 }
            return data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: at, as: UInt32.self)) }
        }
        func number() throws -> Float {
            let value = Float(bitPattern: try word())
            guard value.isFinite else { throw Damaged() }
            return value
        }
        guard data.starts(with: Data("FIG1".utf8)) else { throw Damaged() }
        at = 4
        let points = Int(try word()), faces = Int(try word())
        guard try word() == 4, try word() == 3, points < 100_000, faces < 200_000 else { throw Damaged() }
        func index() throws -> Int {
            let value = Int(try word())
            guard value < points else { throw Damaged() }
            return value
        }
        positions = try (0..<points).map { _ in SIMD3(try number(), try number(), try number()) }
        moves = try (0..<4).map { _ in try (0..<points).map { _ in SIMD2(try number(), try number()) } }
        triangles = try (0..<faces * 3).map { _ in UInt32(try index()) }
        tapes = try (0..<3).map { _ in
            let count = Int(try word())
            guard count > 2, count < points else { throw Damaged() }
            return try (0..<count).map { _ in Crossing(a: try index(), b: try index(), share: Double(try number())) }
        }
    }

    /// Nil when this body cannot be drawn at these sizes, such as a chest
    /// under about 86 cm, which its shoulders are too broad for.
    public func mesh(_ sizes: FigureSizes) -> FigureMesh? {
        guard let amounts = amounts(for: sizes) else { return nil }
        let shares = shares(of: amounts).map(Float.init)
        var mesh = FigureMesh()
        mesh.triangles = triangles
        mesh.positions = positions.indices.map { i in
            var move = SIMD2<Float>.zero
            for (field, share) in zip(moves, shares) where share != 0 { move += field[i] * share }
            return positions[i] + SIMD3(move.x, 0, move.y)
        }
        mesh.normals = Self.normals(mesh.positions, triangles)
        return mesh
    }

    /// What a tape around the drawn body reads. It bridges hollows, as a real
    /// one does.
    public func tapeCm(at tape: Tape, on mesh: FigureMesh) -> Double {
        convexHullPerimeter(tapes[tape.rawValue].map { c in
            let a = SIMD3<Double>(mesh.positions[c.a]), b = SIMD3<Double>(mesh.positions[c.b])
            let p = a + (b - a) * c.share
            return SIMD2(p.x, p.z)
        }) * 100
    }

    /// How far to go with waist, chest and hips so that all three tapes read
    /// the wanted sizes. The moves overlap, so they are solved together.
    private func amounts(for sizes: FigureSizes) -> SIMD3<Double>? {
        let wanted = SIMD3(sizes.waistCm, sizes.chestCm, sizes.hipsCm)
        func readings(_ amounts: SIMD3<Double>) -> SIMD3<Double> {
            let shares = shares(of: amounts)
            func at(_ i: Int) -> SIMD2<Double> {
                var p = SIMD2(Double(positions[i].x), Double(positions[i].z))
                for (field, share) in zip(moves, shares) { p += SIMD2<Double>(field[i]) * share }
                return p
            }
            let cm = tapes.map { tape in
                convexHullPerimeter(tape.map { c in at(c.a) + (at(c.b) - at(c.a)) * c.share }) * 100
            }
            return SIMD3(cm[0], cm[1], cm[2])
        }
        var amounts = SIMD3<Double>.zero
        for _ in 0..<15 {
            let now = readings(amounts), missing = wanted - now
            if max(abs(missing.x), abs(missing.y), abs(missing.z)) < 0.01 { return amounts }
            let step = 0.01
            let x = (readings(amounts + [step, 0, 0]) - now) / step
            let y = (readings(amounts + [0, step, 0]) - now) / step
            let z = (readings(amounts + [0, 0, step]) - now) / step
            let whole = (x * cross(y, z)).sum()
            guard abs(whole) > 1e-9 else { return nil }
            amounts += SIMD3((missing * cross(y, z)).sum(), (x * cross(missing, z)).sum(), (x * cross(y, missing)).sum()) / whole
        }
        return nil
    }

    /// The file has separate moves for a larger and a smaller waist.
    private func shares(of amounts: SIMD3<Double>) -> [Double] {
        [max(amounts.x, 0), min(amounts.x, 0), amounts.y, amounts.z]
    }

    private static func normals(_ positions: [SIMD3<Float>], _ triangles: [UInt32]) -> [SIMD3<Float>] {
        var sums = [SIMD3<Float>](repeating: .zero, count: positions.count)
        for t in stride(from: 0, to: triangles.count, by: 3) {
            let a = Int(triangles[t]), b = Int(triangles[t + 1]), c = Int(triangles[t + 2])
            let face = cross(positions[b] - positions[a], positions[c] - positions[a])
            sums[a] += face; sums[b] += face; sums[c] += face
        }
        return sums.map { sum in
            let length = (sum * sum).sum().squareRoot()
            return length > 0 ? sum / length : [0, 1, 0]
        }
    }
}

private func cross<Number: BinaryFloatingPoint & SIMDScalar>(_ a: SIMD3<Number>, _ b: SIMD3<Number>) -> SIMD3<Number> {
    SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}
