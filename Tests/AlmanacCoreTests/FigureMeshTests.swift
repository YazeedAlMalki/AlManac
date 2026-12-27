import Foundation
import Testing
@testable import AlmanacCore

/// The body figure must not show a change the person did not have, so these
/// read sizes back off the drawn surface, not off the numbers that were asked
/// for (docs/superpowers/specs/2026-12-25-body-figure-design.md, "Failure").
@Suite("Body figure mesh")
struct FigureMeshTests {
    struct Kind: Hashable, Sendable, CustomStringConvertible {
        let sex: BiologicalSex, type: BodyType
        var description: String { "\(sex.rawValue) \(type.rawValue)" }
        static let all = [BiologicalSex.male, .female].flatMap { sex in BodyType.allCases.map { Kind(sex: sex, type: $0) } }
    }

    private static let bodies = Dictionary(uniqueKeysWithValues: Kind.all.map { kind in (kind, Result { try FigureBody(sex: kind.sex, bodyType: kind.type) }) })
    private static let order: [BodyMeasurementType] = [.neck, .shoulders, .chest, .waist, .hips, .arm, .forearm, .thigh, .calf]

    private func body(_ kind: Kind) throws -> FigureBody { try #require(Self.bodies[kind]).get() }

    private static func sizes(_ cm: Double...) -> [FigurePart: Double] {
        Dictionary(uniqueKeysWithValues: zip(order, cm).map { (FigurePart($0), $1) })
    }

    private static func ordinary(_ sex: BiologicalSex) -> [FigurePart: Double] {
        sex == .male ? sizes(38.5, 117, 99, 88, 99, 33, 28.5, 58, 38) : sizes(32.5, 103, 94, 82, 101, 29.5, 24.5, 60, 36.5)
    }

    /// Made-up sizes from very thin to very large, for this sex.
    private static func range(_ sex: BiologicalSex) -> [[FigurePart: Double]] {
        sex == .male
            ? [sizes(34, 105, 84, 69, 87, 26, 25, 48, 32), ordinary(sex), sizes(49, 147, 137, 136, 130, 50, 37, 84, 52)]
            : [sizes(29.5, 92, 79, 64, 87, 22.5, 21.5, 48.5, 30.5), ordinary(sex), sizes(40.5, 131, 132, 128, 136, 47.5, 32.5, 89, 51.5)]
    }

    /// Cuts the drawn triangles with a plane and puts a tape around the loop
    /// of skin nearest the tape's middle, without the body file's own list of
    /// where the tape goes.
    private func slicedTapeCm(_ mesh: FigureMesh, _ tape: (middle: SIMD3<Double>, normal: SIMD3<Double>), where counts: (Int) -> Bool = { _ in true }) -> Double {
        var u = SIMD3<Double>(1, 0, 0) - tape.normal * tape.normal.x
        u /= (u * u).sum().squareRoot()
        let n = tape.normal, v = SIMD3(n.y * u.z - n.z * u.y, n.z * u.x - n.x * u.z, n.x * u.y - n.y * u.x)
        let above = mesh.positions.map { ((SIMD3<Double>($0) - tape.middle) * n).sum() }
        var ends: [[UInt32]: SIMD2<Double>] = [:], links: [[UInt32]: [[UInt32]]] = [:]
        for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
            guard (t..<t + 3).allSatisfy({ counts(Int(mesh.triangles[$0])) }) else { continue }
            var cut: [[UInt32]] = []
            for i in 0..<3 {
                let one = mesh.triangles[t + i], two = mesh.triangles[t + (i + 1) % 3], a = min(one, two), b = max(one, two)
                let p = above[Int(a)], q = above[Int(b)]
                guard (p < 0) != (q < 0) else { continue }
                let from = SIMD3<Double>(mesh.positions[Int(a)]), to = SIMD3<Double>(mesh.positions[Int(b)])
                let at = from + (to - from) * (p / (p - q)) - tape.middle
                ends[[a, b]] = SIMD2((at * u).sum(), (at * v).sum()); cut.append([a, b])
            }
            if cut.count == 2 { links[cut[0], default: []].append(cut[1]); links[cut[1], default: []].append(cut[0]) }
        }
        guard let start = ends.min(by: { ($0.value * $0.value).sum() < ($1.value * $1.value).sum() })?.key else { return 0 }
        var seen: Set<[UInt32]> = [start], next = [start]
        while let point = next.popLast() { for other in links[point] ?? [] where seen.insert(other).inserted { next.append(other) } }
        return convexHullPerimeter(seen.map { ends[$0]! }) * 100
    }

    @Test("All nine drawn parts measure what was asked, for each sex and body type", arguments: Kind.all)
    func theDrawnSizesMeasureWhatWasAsked(kind: Kind) throws {
        let body = try body(kind)
        for sizes in Self.range(kind.sex) {
            let mesh = try #require(body.mesh(sizes, heightCm: 170))
            for tape in FigureBody.Tape.all {
                let asked = try #require(sizes[FigurePart(tape.type)])
                #expect(abs(body.tapeCm(at: tape, on: mesh) - asked) < 0.1, "\(tape) \(asked)")
                // A cut at chest height runs into the arms, which a tape goes
                // under, and one around a very large arm runs into the armpit.
                guard tape.type != .chest else { continue }
                let cut = slicedTapeCm(mesh, body.plane(of: tape, on: mesh)) { tape.type != .arm || body.parts[$0] == .arm }
                // Growing arms tilt the shoulder loop a little, so a flat cut
                // there differs by up to half a percent at the largest sizes.
                #expect(abs(cut - asked) < (tape.type == .shoulders ? asked * 0.005 : 0.3), "cut: \(tape) \(asked)")
            }
        }
    }

    @Test("Left and right are drawn at their own sizes, the left on the body's left")
    func eachSideHasItsOwnSize() throws {
        let body = try body(Kind(sex: .male, type: .average))
        var sizes = Self.ordinary(.male)
        sizes[FigurePart(.arm, .left)] = 30; sizes[FigurePart(.arm, .right)] = 38
        sizes[FigurePart(.thigh, .left)] = 63; sizes[FigurePart(.thigh, .right)] = 53
        let mesh = try #require(body.mesh(sizes, heightCm: 175))
        for (tape, cm) in [(FigureBody.Tape(type: .arm, side: .left), 30.0), (.init(type: .arm, side: .right), 38), (.init(type: .thigh, side: .left), 63), (.init(type: .thigh, side: .right), 53)] {
            #expect(abs(body.tapeCm(at: tape, on: mesh) - cm) < 0.1)
            #expect((body.plane(of: tape, on: mesh).middle.x > 0) == (tape.side == .left))
        }
    }

    @Test("The shoulders are measured around the arms as well")
    func shouldersMeasureAroundTheArms() throws {
        let body = try body(Kind(sex: .male, type: .average))
        let mesh = try #require(body.mesh(Self.ordinary(.male), heightCm: 175))
        let level = body.plane(of: .init(type: .shoulders, side: nil), on: mesh).middle.y
        let widest = mesh.positions.indices.filter { abs(Double(mesh.positions[$0].y) - level) < 0.02 }.max { mesh.positions[$0].x < mesh.positions[$1].x }!
        #expect(body.parts[widest] == .arm)
        // A loop that reaches the outside of both arms is at least twice that wide.
        #expect(body.tapeCm(at: .init(type: .shoulders, side: nil), on: mesh) > Double(mesh.positions[widest].x) * 400)
    }

    @Test("The same sizes on a taller person are drawn taller, not larger")
    func heightScalesTheBody() throws {
        let body = try body(Kind(sex: .female, type: .average)), tape = FigureBody.Tape(type: .waist, side: nil)
        let short = try #require(body.mesh(Self.ordinary(.female), heightCm: 155)), tall = try #require(body.mesh(Self.ordinary(.female), heightCm: 180))
        #expect(abs(body.tapeCm(at: tape, on: short) - body.tapeCm(at: tape, on: tall)) < 0.1)
        let ratio = tall.positions.map(\.y).max()! / short.positions.map(\.y).max()!
        #expect(abs(ratio - 180 / 155) < 0.01)
    }

    @Test("Changing the waist leaves every other part alone")
    func changingTheWaistMovesOnlyTheTorso() throws {
        let body = try body(Kind(sex: .male, type: .average))
        var sizes = Self.ordinary(.male)
        let before = try #require(body.mesh(sizes, heightCm: 175))
        sizes[FigurePart(.waist)] = 92
        let after = try #require(body.mesh(sizes, heightCm: 175))
        for i in before.positions.indices where [.neck, .thigh, .calf].contains(body.parts[i]) && before.positions[i].y < 0.70 || before.positions[i].y > 1.46 {
            let moved = after.positions[i] - before.positions[i]
            #expect((moved * moved).sum().squareRoot() < 0.0005)
        }
        for tape in FigureBody.Tape.all where tape.type != .waist {
            #expect(abs(body.tapeCm(at: tape, on: after) - body.tapeCm(at: tape, on: before)) < 0.05, "\(tape)")
        }
        #expect(before != after)
    }

    @Test("A bigger waist changes the belly and flanks together, not a narrow band")
    func theWaistChangesOverAWideArea() throws {
        let body = try body(Kind(sex: .male, type: .average))
        var sizes = Self.ordinary(.male)
        let before = try #require(body.mesh(sizes, heightCm: 175))
        sizes[FigurePart(.waist)] = 98
        let after = try #require(body.mesh(sizes, heightCm: 175))
        for height in [0.98, 1.02, 1.12, 1.16] {
            let level = (middle: SIMD3<Double>(0, height, 0), normal: SIMD3<Double>(0, 1, 0))
            #expect(slicedTapeCm(after, level) - slicedTapeCm(before, level) > 3, "\(height)")
        }
    }

    @Test("Arms clear the body and the legs do not cross, at every size", arguments: Kind.all)
    func limbsDoNotPassThroughEachOther(kind: Kind) throws {
        let body = try body(kind)
        for sizes in Self.range(kind.sex) {
            let mesh = try #require(body.mesh(sizes, heightCm: 175))
            // The body's widest point in each small patch of height and depth.
            func patch(_ p: SIMD3<Float>) -> [Int] { [p.x > 0 ? 1 : 0, Int(p.y / 0.015), Int(((p.z + 1) / 0.02))] }
            var edge: [[Int]: Float] = [:]
            for (p, part) in zip(mesh.positions, body.parts) where part != .arm && part != .forearm { edge[patch(p)] = max(edge[patch(p)] ?? 0, abs(p.x)) }
            var through = 0
            for (p, part) in zip(mesh.positions, body.parts) where part == .forearm && abs(p.x) < edge[patch(p)] ?? 0 { through += 1 }
            #expect(through == 0)
            for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
                let corners = mesh.triangles[t..<t + 3].map { mesh.positions[Int($0)] }
                guard corners.allSatisfy({ $0.y < 0.70 }) else { continue }
                #expect(corners.allSatisfy { $0.x > 0 } || corners.allSatisfy { $0.x < 0 })
            }
        }
    }

    @Test("The skin is closed, faces outwards and has a person's volume", arguments: Kind.all)
    func theSurfaceIsClosed(kind: Kind) throws {
        let mesh = try #require(try body(kind).mesh(Self.ordinary(kind.sex), heightCm: 170))
        // Compared by position: the neck cut has its own copy of the edge.
        var uses: [Set<SIMD3<Float>>: Int] = [:], volume: Float = 0
        for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
            let c = mesh.triangles[t..<t + 3].map { mesh.positions[Int($0)] }
            for i in 0..<3 { uses[[c[i], c[(i + 1) % 3]], default: 0] += 1 }
            volume += (c[0] * SIMD3(c[1].y * c[2].z - c[1].z * c[2].y, c[1].z * c[2].x - c[1].x * c[2].z, c[1].x * c[2].y - c[1].y * c[2].x)).sum() / 6
        }
        #expect(uses.values.allSatisfy { $0 == 2 })
        #expect(volume > 0.045 && volume < 0.10, "in cubic metres: \(volume)")
        #expect(mesh.normals.count == mesh.positions.count)
        #expect(mesh.normals.allSatisfy { abs(($0 * $0).sum() - 1) < 0.01 })
    }

    @Test("A size this body cannot take, or a missing one, is refused, not drawn wrong")
    func anImpossibleSizeIsRefused() throws {
        let body = try body(Kind(sex: .male, type: .average))
        var sizes = Self.ordinary(.male)
        for chest in [50.0, 65, 220] {
            sizes[FigurePart(.chest)] = chest
            #expect(body.mesh(sizes, heightCm: 175) == nil, "\(chest)")
        }
        sizes[FigurePart(.chest)] = nil
        #expect(body.mesh(sizes, heightCm: 175) == nil)
        #expect(body.mesh(Self.ordinary(.male), heightCm: 0) == nil)
    }

    @Test("There is a body only for male and female, so the app has to ask")
    func otherSexesHaveNoBody() {
        #expect(throws: FigureBody.Damaged.self) { try FigureBody(sex: .notSet, bodyType: .average) }
    }

    @Test("A damaged body file is refused")
    func aDamagedFileIsRefused() {
        #expect(throws: FigureBody.Damaged.self) { try FigureBody(data: Data("FIG2".utf8), bodyType: .average) }
        #expect(throws: FigureBody.Damaged.self) { try FigureBody(data: Data(repeating: 255, count: 400), bodyType: .average) }
        #expect(throws: FigureBody.Damaged.self) { try FigureBody(data: Data("FIG2".utf8) + Data(repeating: 0, count: 40), bodyType: .muscular) }
    }
}
