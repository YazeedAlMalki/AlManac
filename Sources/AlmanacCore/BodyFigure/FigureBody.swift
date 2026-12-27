import Foundation

/// A headless body made from MakeHuman's CC0 shapes, which can be drawn with
/// any size for each of its nine parts.
///
/// `tools/body-figure/bake_body.py` makes the file, one for each sex. It holds
/// a starting shape for each body type and the ways its skin can move, each
/// spread over a wide area so that a change looks like a body's and not like a
/// band.
public struct FigureBody: Sendable {
    public struct Damaged: Error {}

    /// A tape on the drawn body: a part, and for a limb which one.
    public struct Tape: Hashable, Sendable {
        public let type: BodyMeasurementType, side: BodyMeasurementSide?

        /// In the file's order.
        public static let all: [Tape] = [.neck, .shoulders, .chest, .waist, .hips].map { Tape(type: $0, side: nil) }
            + [BodyMeasurementType.arm, .forearm, .thigh, .calf].flatMap { [Tape(type: $0, side: .left), Tape(type: $0, side: .right)] }
    }

    /// Where a tape crosses the edge between two points.
    private struct Crossing { var a: Int, b: Int, share: Double }
    private struct Move { var point: Int, by: SIMD3<Float> }
    private struct Loop { var normal: SIMD3<Double>, crossings: [Crossing] }

    /// The part each point belongs to. The left is the body's own left, +x.
    public let parts: [BodyMeasurementType]
    private let positions: [SIMD3<Float>], triangles: [UInt32]
    /// How much a point swings with its arm, and how much it is part of a leg.
    private let swing: [Float], leg: [Float]
    private let shoulder: SIMD2<Float>
    /// One for each tape, then the one that makes the waist smaller.
    private let moves: [[Move]]
    private let loops: [Loop]
    /// How tall the file's bodies would be with their heads on, in metres.
    private static let height = 1.75

    /// The body for a sex and body type. Only male and female have one; for
    /// anyone else the app asks which shape to use.
    public init(sex: BiologicalSex, bodyType: BodyType) throws {
        guard sex == .male || sex == .female,
              let url = Bundle.module.url(forResource: "figure-\(sex.rawValue)", withExtension: "dat") else { throw Damaged() }
        try self.init(data: Data(contentsOf: url, options: .mappedIfSafe), bodyType: bodyType)
    }

    /// The body a figure file holds for a body type.
    public init(data: Data, bodyType: BodyType) throws {
        var file = Reader(data: data)
        guard data.starts(with: Data("FIG2".utf8)) else { throw Damaged() }
        file.at = 4
        let points = Int(try file.word()), faces = Int(try file.word())
        guard points < 100_000, faces < 200_000 else { throw Damaged() }
        triangles = try (0..<faces * 3).map { _ in UInt32(try file.index(below: points)) }
        parts = try (0..<points).map { _ in
            let part = try file.byte()
            guard part < 9 else { throw Damaged() }
            return Tape.all[part < 5 ? part : part * 2 - 5].type
        }
        file.at += (4 - points % 4) % 4
        swing = try (0..<points).map { _ in try file.number() }
        leg = try (0..<points).map { _ in try file.number() }

        for _ in 0..<(BodyType.allCases.firstIndex(of: bodyType) ?? 0) { try file.skipShape(points: points) }
        positions = try (0..<points).map { _ in SIMD3(try file.number(), try file.number(), try file.number()) }
        let fields = try (0..<10).map { _ in
            try (0..<file.count(below: points + 1)).map { _ in
                let point = try file.index(below: points)
                let by = SIMD3(try file.small(), try file.small(), try file.small())
                file.at += 2
                return Move(point: point, by: by / 100_000)
            }
        }
        shoulder = SIMD2(try file.number(), try file.number())
        loops = try Tape.all.map { _ in
            let normal = SIMD3(Double(try file.number()), Double(try file.number()), Double(try file.number()))
            let count = try file.count(below: points)
            guard count > 2 else { throw Damaged() }
            return Loop(normal: normal, crossings: try (0..<count).map { _ in
                Crossing(a: try file.index(below: points), b: try file.index(below: points), share: Double(try file.number()))
            })
        }
        // Neck, shoulders, chest, more waist, less waist, hips; then the limbs,
        // which the file holds for both sides at once.
        let start = positions
        let limbs = fields[6...].flatMap { field in
            [field.filter { start[$0.point].x >= 0 }, field.filter { start[$0.point].x < 0 }]
        }
        moves = [fields[0], fields[1], fields[2], fields[3], fields[5]] + limbs + [fields[4]]
    }

    /// The body with these sizes, as tall as the person. A limb without its
    /// own side takes the size given for both.
    ///
    /// Nil when a size is missing, or when this body cannot be drawn at these
    /// sizes; it is never drawn at other ones.
    public func mesh(_ sizes: [FigurePart: Double], heightCm: Double) -> FigureMesh? {
        guard heightCm > 0 else { return nil }
        // Everything is solved at the file's own height, then scaled.
        let scale = heightCm / 100 / Self.height
        var wanted: [Double] = []
        for tape in Tape.all {
            guard let cm = sizes[FigurePart(tape.type, tape.side)] ?? sizes[FigurePart(tape.type)] else { return nil }
            wanted.append(cm / 100 / scale)
        }
        guard let amounts = amounts(for: wanted) else { return nil }
        var points = positions
        for (move, share) in zip(moves, shares(of: amounts)) where share != 0 {
            for one in move { points[one.point] += one.by * Float(share) }
        }
        for i in points.indices where leg[i] > 0 { points[i].x = apart(points[i].x, i) }
        swingArmsClear(&points)
        guard !isFolded(points) else { return nil }
        var mesh = FigureMesh()
        mesh.triangles = triangles
        mesh.positions = points.map { $0 * Float(scale) }
        mesh.normals = Self.normals(mesh.positions, triangles)
        return mesh
    }

    /// What a tape around the drawn body reads, held square to the part. It
    /// bridges hollows, as a real one does.
    public func tapeCm(at tape: Tape, on mesh: FigureMesh) -> Double {
        let plane = plane(of: tape, on: mesh), (u, v) = Self.axes(squareTo: plane.normal)
        return convexHullPerimeter(points(of: tape, on: mesh).map { SIMD2(dot($0, u), dot($0, v)) }) * 100
    }

    /// Where a tape lies on the drawn body: the middle of its loop, and the
    /// direction square to it.
    func plane(of tape: Tape, on mesh: FigureMesh) -> (middle: SIMD3<Double>, normal: SIMD3<Double>) {
        let points = points(of: tape, on: mesh), middle = points.reduce(.zero, +) / Double(points.count)
        // An arm may have swung out since the file was made: find its new
        // direction from the loop itself.
        let (u, v) = Self.axes(squareTo: loops[Tape.all.firstIndex(of: tape)!].normal)
        let around = points.map { $0 - middle }.sorted { atan2(dot($0, v), dot($0, u)) < atan2(dot($1, v), dot($1, u)) }
        let normal = around.indices.reduce(SIMD3<Double>.zero) { $0 + cross(around[$1], around[($1 + 1) % around.count]) }
        return (middle, normal / dot(normal, normal).squareRoot())
    }

    private func points(of tape: Tape, on mesh: FigureMesh) -> [SIMD3<Double>] {
        loops[Tape.all.firstIndex(of: tape)!].crossings.map { c in
            let a = SIMD3<Double>(mesh.positions[c.a]), b = SIMD3<Double>(mesh.positions[c.b])
            return a + (b - a) * c.share
        }
    }

    // MARK: Finding the sizes

    /// How far to go with each move so that all the tapes read what is wanted,
    /// in metres. Moves overlap, so they are solved together.
    private func amounts(for wanted: [Double]) -> [Double]? {
        let tapes = loops.map { loop in
            Setup(loop: loop, positions: positions, leg: leg, moves: moves)
        }
        func reading(_ t: Int, _ amounts: [Double]) -> Double {
            let shares = shares(of: amounts)
            var ends = tapes[t].ends
            for (move, by) in tapes[t].moves where shares[move] != 0 {
                for i in ends.indices { ends[i] += by[i] * shares[move] }
            }
            if tapes[t].isLeg { for i in ends.indices { ends[i].x = Double(apart(Float(ends[i].x), tapes[t].points[i])) } }
            let (u, v) = tapes[t].axes
            return convexHullPerimeter(tapes[t].shares.enumerated().map { i, share in
                let p = ends[2 * i] + (ends[2 * i + 1] - ends[2 * i]) * share
                return SIMD2(dot(p, u), dot(p, v))
            })
        }
        var amounts = [Double](repeating: 0, count: wanted.count)
        for round in 0..<25 {
            let now = wanted.indices.map { reading($0, amounts) }
            // Far from its own size a part would reach the number, but look
            // pinched or blown up.
            if round == 0, zip(wanted, now).contains(where: { !(0.68...2.1).contains($0 / $1) }) { return nil }
            let missing = zip(wanted, now).map(-)
            if missing.allSatisfy({ abs($0) < 0.0001 }) { return amounts }
            var slopes = [[Double]](repeating: [Double](repeating: 0, count: wanted.count), count: wanted.count)
            for t in wanted.indices {
                for m in tapes[t].amounts {
                    let step = amounts[m] < 0 ? -0.02 : 0.02
                    var moved = amounts
                    moved[m] += step
                    slopes[t][m] = (reading(t, moved) - now[t]) / step
                }
            }
            guard let change = solve(slopes, missing) else { return nil }
            for m in amounts.indices {
                amounts[m] += min(max(change[m], -6), 6)
                guard abs(amounts[m]) < 60 else { return nil }
            }
        }
        return nil
    }

    /// One tape's points and what moves them, picked out once.
    private struct Setup {
        let points: [Int], shares: [Double], isLeg: Bool
        let ends: [SIMD3<Double>]
        let moves: [(Int, [SIMD3<Double>])]
        /// The sizes that change this tape's reading.
        let amounts: [Int]
        let axes: (SIMD3<Double>, SIMD3<Double>)

        init(loop: Loop, positions: [SIMD3<Float>], leg: [Float], moves: [[Move]]) {
            let points = loop.crossings.flatMap { [$0.a, $0.b] }
            var places: [Int: [Int]] = [:]
            for (i, point) in points.enumerated() { places[point, default: []].append(i) }
            var used: [(Int, [SIMD3<Double>])] = []
            for (m, move) in moves.enumerated() {
                var by = [SIMD3<Double>](repeating: .zero, count: points.count), any = false
                for one in move {
                    for i in places[one.point] ?? [] { by[i] = SIMD3<Double>(one.by); any = true }
                }
                if any { used.append((m, by)) }
            }
            self.points = points
            self.moves = used
            shares = loop.crossings.map(\.share)
            ends = points.map { SIMD3<Double>(positions[$0]) }
            isLeg = points.contains { leg[$0] > 0 }
            amounts = Set(used.map { $0.0 == 13 ? 3 : $0.0 }).sorted()
            axes = FigureBody.axes(squareTo: loop.normal)
        }
    }

    /// The file has separate moves for a larger and a smaller waist.
    private func shares(of amounts: [Double]) -> [Double] {
        var shares = amounts + [min(amounts[3], 0)]
        shares[3] = max(amounts[3], 0)
        return shares
    }

    // MARK: Keeping limbs apart

    /// Legs flatten where they meet, as real ones do, and never cross.
    private func apart(_ x: Float, _ i: Int) -> Float {
        let gap = 0.002 * leg[i]
        if positions[i].x > gap { return max(x, gap) }
        if positions[i].x < -gap { return min(x, -gap) }
        return x
    }

    /// Turns each arm out from the shoulder, only as far as it takes to clear
    /// the body beside it. Turning does not change the arm's own size.
    private func swingArmsClear(_ points: inout [SIMD3<Float>]) {
        let row: Float = 0.02, column: Float = 0.03
        func cell(_ p: SIMD3<Float>) -> SIMD2<Int> { [Int((p.y / row).rounded(.down)), Int((p.z / column).rounded(.down))] }
        for side: Float in [1, -1] {
            var body: [SIMD2<Int>: Float] = [:]
            for i in points.indices where parts[i] != .arm && parts[i] != .forearm && points[i].x * side > 0 {
                body[cell(points[i])] = max(body[cell(points[i])] ?? 0, points[i].x * side)
            }
            var turn: Float = 0
            for i in points.indices where swing[i] > 0.95 && points[i].x * side > 0 {
                let p = points[i], lever = shoulder.y - p.y, at = cell(p)
                guard lever > 0.22 else { continue }
                for y in -1...1 {
                    for z in -1...1 {
                        guard let edge = body[at &+ [y, z]] else { continue }
                        turn = max(turn, (edge + 0.012 - p.x * side) / lever)
                    }
                }
            }
            turn = min(turn, 0.6)
            guard turn > 0 else { continue }
            for i in points.indices where swing[i] > 0 && positions[i].x * side > 0 {
                let angle = turn * swing[i], x = points[i].x * side - shoulder.x, y = points[i].y - shoulder.y
                points[i].x = side * (shoulder.x + x * cos(angle) - y * sin(angle))
                points[i].y = shoulder.y + x * sin(angle) + y * cos(angle)
            }
        }
    }

    /// Whether the skin has turned inside out anywhere that shows.
    private func isFolded(_ points: [SIMD3<Float>]) -> Bool {
        var all: Float = 0, turned: Float = 0
        for t in stride(from: 0, to: triangles.count, by: 3) {
            let (a, b, c) = (Int(triangles[t]), Int(triangles[t + 1]), Int(triangles[t + 2]))
            let old = cross(positions[b] - positions[a], positions[c] - positions[a])
            let new = cross(points[b] - points[a], points[c] - points[a])
            let area = (old * old).sum().squareRoot()
            all += area
            if (old * new).sum() < 0 { turned += area }
        }
        return turned > all * 0.002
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

    fileprivate static func axes(squareTo normal: SIMD3<Double>) -> (SIMD3<Double>, SIMD3<Double>) {
        let across = SIMD3<Double>(1, 0, 0) - normal * normal.x
        let u = across / dot(across, across).squareRoot()
        return (u, cross(normal, u))
    }
}

/// Reads a figure file, refusing anything that does not fit.
private struct Reader {
    let data: Data
    var at = 0

    mutating func word() throws -> UInt32 {
        guard at + 4 <= data.count else { throw FigureBody.Damaged() }
        defer { at += 4 }
        return data.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(fromByteOffset: at, as: UInt32.self)) }
    }

    mutating func byte() throws -> Int {
        guard at < data.count else { throw FigureBody.Damaged() }
        defer { at += 1 }
        return Int(data[data.startIndex + at])
    }

    /// A signed 16-bit number, in hundredths of a millimetre.
    mutating func small() throws -> Float {
        guard at + 2 <= data.count else { throw FigureBody.Damaged() }
        defer { at += 2 }
        return data.withUnsafeBytes { Float(Int16(littleEndian: $0.loadUnaligned(fromByteOffset: at, as: Int16.self))) }
    }

    mutating func number() throws -> Float {
        let value = Float(bitPattern: try word())
        guard value.isFinite else { throw FigureBody.Damaged() }
        return value
    }

    mutating func index(below limit: Int) throws -> Int {
        let value = Int(try word())
        guard value < limit else { throw FigureBody.Damaged() }
        return value
    }

    mutating func count(below limit: Int) throws -> Int { try index(below: limit) }

    mutating func skipShape(points: Int) throws {
        at += points * 12
        for _ in 0..<10 { at += try count(below: points + 1) * 12 }
        at += 8
        for _ in FigureBody.Tape.all { at += 12; at += try count(below: points) * 12 }
        guard at <= data.count else { throw FigureBody.Damaged() }
    }
}

/// Solves a small set of linear equations; nil when they have no one answer.
private func solve(_ rows: [[Double]], _ right: [Double]) -> [Double]? {
    var rows = zip(rows, right).map { $0 + [$1] }
    let n = right.count
    for i in 0..<n {
        guard let best = (i..<n).max(by: { abs(rows[$0][i]) < abs(rows[$1][i]) }), abs(rows[best][i]) > 1e-9 else { return nil }
        rows.swapAt(i, best)
        for r in 0..<n where r != i && rows[r][i] != 0 {
            let share = rows[r][i] / rows[i][i]
            for c in i...n { rows[r][c] -= rows[i][c] * share }
        }
    }
    return (0..<n).map { rows[$0][n] / rows[$0][$0] }
}

private func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }

private func cross<Number: BinaryFloatingPoint & SIMDScalar>(_ a: SIMD3<Number>, _ b: SIMD3<Number>) -> SIMD3<Number> {
    SIMD3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
}
