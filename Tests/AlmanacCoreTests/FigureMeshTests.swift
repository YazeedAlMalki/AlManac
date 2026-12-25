import Foundation
import Testing
@testable import AlmanacCore

/// The body figure must not show a change the person did not have, so these
/// read sizes back off the drawn points, not off the numbers that were asked
/// for (docs/superpowers/specs/2026-12-25-body-figure-design.md, "Failure").
@Suite("Body figure mesh")
struct FigureMeshTests {

    private func torso(waist: Double, chest: Double) -> FigureMesh {
        FigureMeshBuilder.torso(.testBody(waistCm: waist, chestCm: chest))
    }

    @Test("The drawn waist and chest measure what was asked",
          arguments: [(65.0, 130.0), (90, 100), (125, 80)])
    func theDrawnWaistAndChestMeasureWhatWasAsked(waist: Double, chest: Double) throws {
        let torso = torso(waist: waist, chest: chest)
        #expect(abs(try #require(torso.tapeCm(at: .waist)) - waist) < 0.1)
        #expect(abs(try #require(torso.tapeCm(at: .chest)) - chest) < 0.1)
    }

    @Test("The fixed parts measure what the test body says")
    func theFixedPartsMeasureWhatTheTestBodySays() throws {
        let shape = FigureShape.testBody(waistCm: 90, chestCm: 100)
        let pieces = [FigureMeshBuilder.torso(shape)] + FigureMeshBuilder.limbs(shape)
        #expect(pieces.count == 5)
        for part in FigurePart.allCases {
            let wanted = try #require(shape.circumferencesCm[part])
            let drawn = pieces.compactMap { $0.tapeCm(at: part) }
            let expectedCount = [.arm, .forearm, .thigh, .calf].contains(part) ? 2 : 1
            #expect(drawn.count == expectedCount, "\(part)")
            for tape in drawn { #expect(abs(tape - wanted) < 0.1, "\(part)") }
        }
    }

    @Test("Changing the waist does not move the neck, shoulders, chest or hips")
    func changingTheWaistLeavesTheChestAndHipsAlone() throws {
        let before = torso(waist: 90, chest: 100), after = torso(waist: 80, chest: 100)
        for part in [FigurePart.neck, .shoulders, .chest, .hips] {
            let points = try #require(before.ringPoints(at: part))
            #expect(points == after.ringPoints(at: part), "\(part)")
        }
        #expect(before.ringPoints(at: .waist) != after.ringPoints(at: .waist))
    }

    @Test("No bulge or pinch between measured rings",
          arguments: [(65.0, 130.0), (90, 100), (125, 80), (100, 100)])
    func noBulgeBetweenMeasuredRings(waist: Double, chest: Double) throws {
        let torso = torso(waist: waist, chest: chest)
        for (from, to) in [(FigurePart.shoulders, FigurePart.chest), (.chest, .waist), (.waist, .hips)] {
            let tapes = torso.ringTapesCm(from: from, to: to)
            #expect(tapes.count > 5)
            let ends = [try #require(tapes.first), try #require(tapes.last)]
            for tape in tapes {
                #expect(tape >= ends.min()! - 0.1 && tape <= ends.max()! + 0.1, "\(from) to \(to)")
            }
        }
    }

    @Test("The size never turns a corner from one ring to the next",
          arguments: [(65.0, 130.0), (90, 100), (115, 105), (125, 80)])
    func theTorsoHasNoCreases(waist: Double, chest: Double) throws {
        let torso = torso(waist: waist, chest: chest)
        let neck = try #require(torso.rings.firstIndex { $0.part == .neck })
        let hips = try #require(torso.rings.firstIndex { $0.part == .hips })
        let rings = torso.rings[neck...hips].map { ring in
            let points = Array(torso.positions[ring.start..<ring.start + FigureMesh.pointsPerRing])
            let edges = points.indices.map { i -> Double in
                let edge = points[i] - points[(i + 1) % points.count]
                return Double((edge * edge).sum().squareRoot())
            }
            return (height: Double(points[0].y) * 100, tape: edges.reduce(0, +) * 100)
        }
        // Centimetres of tape gained or lost for each centimetre of height.
        let slopes = zip(rings, rings.dropFirst()).map { ($1.tape - $0.tape) / ($0.height - $1.height) }
        for (above, below) in zip(slopes, slopes.dropFirst()) { #expect(abs(below - above) < 2) }
    }

    @Test("Every piece is a closed surface", arguments: [(65.0, 130.0), (90, 100), (125, 80)])
    func theSurfaceIsClosed(waist: Double, chest: Double) {
        let shape = FigureShape.testBody(waistCm: waist, chestCm: chest)
        for piece in [FigureMeshBuilder.torso(shape)] + FigureMeshBuilder.limbs(shape) {
            // Compared by position: a flat cut has its own copy of the edge
            // points so that it can be shaded as a sharp edge.
            var uses: [Set<SIMD3<Float>>: Int] = [:]
            for t in stride(from: 0, to: piece.triangles.count, by: 3) {
                let corners = piece.triangles[t..<t + 3].map { piece.positions[Int($0)] }
                for i in 0..<3 { uses[[corners[i], corners[(i + 1) % 3]], default: 0] += 1 }
            }
            #expect(!uses.isEmpty)
            #expect(uses.values.allSatisfy { $0 == 2 })
        }
    }

    @Test("Every normal can be shaded, and points outwards at the waist")
    func everyNormalIsUsable() throws {
        let shape = FigureShape.testBody(waistCm: 90, chestCm: 100)
        for piece in [FigureMeshBuilder.torso(shape)] + FigureMeshBuilder.limbs(shape) {
            #expect(piece.normals.count == piece.positions.count)
            for n in piece.normals {
                let length = (n * n).sum().squareRoot()
                #expect(length.isFinite && abs(length - 1) < 0.001)
            }
        }
        let torso = FigureMeshBuilder.torso(shape)
        let waist = try #require(torso.ringPoints(at: .waist))
        let centre = waist.reduce(SIMD3<Float>.zero, +) / Float(waist.count)
        for quarter in 0..<4 {
            let point = waist[quarter * waist.count / 4]
            let normal = try #require(torso.normal(at: .waist, point: quarter * waist.count / 4))
            #expect(((point - centre) * normal).sum() > 0)
        }
    }
}
