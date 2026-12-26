import Foundation
import Testing
@testable import AlmanacCore

/// The body figure must not show a change the person did not have, so these
/// read sizes back off the drawn surface, not off the numbers that were asked
/// for (docs/superpowers/specs/2026-12-25-body-figure-design.md, "Failure").
@Suite("Body figure mesh")
struct FigureMeshTests {
    private static let extremes: [FigureSizes] = [
        .init(waistCm: 65, chestCm: 130), .init(waistCm: 82, chestCm: 102), .init(waistCm: 115, chestCm: 105),
        .init(waistCm: 125, chestCm: 88), .init(waistCm: 125, chestCm: 130), .init(waistCm: 65, chestCm: 88)
    ]

    private func body() throws -> FigureBody {
        let root = URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try FigureBody(data: Data(contentsOf: root.appending(path: "Native/BodyFigureTest/App/figure-body.dat")))
    }

    /// Cuts the drawn triangles level at `height` and puts a tape around the
    /// loop of skin that surrounds the middle of the body.
    private func slicedTapeCm(_ mesh: FigureMesh, height: Float) -> Double {
        var ends: [[UInt32]: SIMD2<Double>] = [:], links: [[UInt32]: [[UInt32]]] = [:]
        for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
            let corners = Array(mesh.triangles[t..<t + 3]); var cut: [[UInt32]] = []
            for i in 0..<3 {
                let (a, b) = (min(corners[i], corners[(i + 1) % 3]), max(corners[i], corners[(i + 1) % 3]))
                let p = mesh.positions[Int(a)], q = mesh.positions[Int(b)]
                guard (p.y < height) != (q.y < height) else { continue }
                let share = (height - p.y) / (q.y - p.y), at = p + (q - p) * share
                ends[[a, b]] = SIMD2(Double(at.x), Double(at.z)); cut.append([a, b])
            }
            if cut.count == 2 { links[cut[0], default: []].append(cut[1]); links[cut[1], default: []].append(cut[0]) }
        }
        // From the frontmost point near the middle, all the way round.
        let start = ends.filter { abs($0.value.x) < 0.03 }.max { $0.value.y < $1.value.y }!.key
        var seen: Set<[UInt32]> = [start], next = [start]
        while let point = next.popLast() { for other in links[point] ?? [] where seen.insert(other).inserted { next.append(other) } }
        return convexHullPerimeter(seen.map { ends[$0]! }) * 100
    }

    @Test("The drawn waist, chest and hips measure what was asked", arguments: extremes)
    func theDrawnSizesMeasureWhatWasAsked(sizes: FigureSizes) throws {
        let body = try body(), mesh = try #require(body.mesh(sizes))
        #expect(abs(body.tapeCm(at: .waist, on: mesh) - sizes.waistCm) < 0.1)
        #expect(abs(body.tapeCm(at: .chest, on: mesh) - sizes.chestCm) < 0.1)
        #expect(abs(body.tapeCm(at: .hips, on: mesh) - sizes.hipsCm) < 0.1)
        // Again without the body file's own list of tape points. The chest is
        // left out: a level cut there runs into the arms.
        #expect(abs(slicedTapeCm(mesh, height: 1.07) - sizes.waistCm) < 0.2)
        #expect(abs(slicedTapeCm(mesh, height: 0.90) - sizes.hipsCm) < 0.2)
    }

    @Test("Changing the waist leaves the neck, shoulders, arms and legs alone")
    func changingTheWaistMovesOnlyTheTorso() throws {
        let body = try body()
        let before = try #require(body.mesh(.init(waistCm: 82, chestCm: 102)))
        let after = try #require(body.mesh(.init(waistCm: 100, chestCm: 102)))
        for (p, q) in zip(before.positions, after.positions) where p.y > 1.46 || p.y < 0.70 || abs(p.x) > 0.30 {
            // The chest holds its size against the waist, which can move the
            // shoulders by an invisible amount.
            let moved = q - p
            #expect((moved * moved).sum().squareRoot() < 0.0005)
        }
        #expect(before != after)
    }

    @Test("A bigger waist changes the belly and flanks together, not a narrow band")
    func theWaistChangesOverAWideArea() throws {
        let body = try body()
        let before = try #require(body.mesh(.init(waistCm: 82, chestCm: 102)))
        let after = try #require(body.mesh(.init(waistCm: 92, chestCm: 102)))
        for height: Float in [0.98, 1.02, 1.12, 1.16] {
            #expect(slicedTapeCm(after, height: height) - slicedTapeCm(before, height: height) > 3, "\(height)")
        }
    }

    @Test("The skin is closed and never folds through itself at the tape", arguments: extremes)
    func theSurfaceIsClosed(sizes: FigureSizes) throws {
        let mesh = try #require(try body().mesh(sizes))
        // Compared by position: the neck cut has its own copy of the edge.
        var uses: [Set<SIMD3<Float>>: Int] = [:], outside: Float = 0
        for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
            let c = mesh.triangles[t..<t + 3].map { mesh.positions[Int($0)] }
            for i in 0..<3 { uses[[c[i], c[(i + 1) % 3]], default: 0] += 1 }
            outside += (c[0] * SIMD3(c[1].y * c[2].z - c[1].z * c[2].y, c[1].z * c[2].x - c[1].x * c[2].z, c[1].x * c[2].y - c[1].y * c[2].x)).sum() / 6
        }
        #expect(uses.values.allSatisfy { $0 == 2 })
        #expect(outside > 0.04 && outside < 0.13, "a person's volume in cubic metres")
        #expect(mesh.normals.count == mesh.positions.count)
        #expect(mesh.normals.allSatisfy { abs(($0 * $0).sum() - 1) < 0.01 })
    }

    @Test("A size this body cannot take is refused, not drawn wrong")
    func anImpossibleSizeIsRefused() throws {
        #expect(try body().mesh(.init(waistCm: 65, chestCm: 70)) == nil)
    }

    @Test("A damaged body file is refused")
    func aDamagedFileIsRefused() {
        #expect(throws: FigureBody.Damaged.self) { try FigureBody(data: Data("FIG1".utf8)) }
        #expect(throws: FigureBody.Damaged.self) { try FigureBody(data: Data(repeating: 255, count: 400)) }
    }
}
