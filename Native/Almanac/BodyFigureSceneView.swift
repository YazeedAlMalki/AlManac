import AlmanacCore
import RealityKit
import SwiftUI

/// Shows a drawn body: lights it, turns it with a sideways drag, and says
/// which part was tapped. All the shape work is in `AlmanacCore/BodyFigure`.
struct BodyFigureSceneView: UIViewRepresentable {
    /// A body to show, and which of its parts are only estimated.
    struct Drawing: Equatable {
        let mesh: FigureMesh
        let parts: [BodyMeasurementType]
        let estimated: Set<FigurePart>
    }

    let drawing: Drawing?
    /// The older body, drawn as a line over the newer one.
    let outline: FigureMesh?
    let onTap: (FigurePart) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)
        context.coordinator.attach(to: view)
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        // Set here, not once: `ARView` does not follow light and dark by itself.
        view.environment.background = .color(UIColor(AlmanacPalette.canvas)
            .resolvedColor(with: UITraitCollection(userInterfaceStyle: context.environment.colorScheme == .dark ? .dark : .light)))
        let coordinator = context.coordinator
        coordinator.onTap = onTap
        coordinator.show(drawing, outline: outline)
    }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTap: (FigurePart) -> Void = { _ in }
        private weak var view: ARView?
        private let body = Entity(), skin = ModelEntity(), line = CAShapeLayer()
        private var drawing: Drawing?, outline: FigureMesh?
        private var edges: [(a: Int, b: Int, faces: (Int, Int))] = []
        private var angle: Float = 0
        private let camera = SIMD3<Float>(0, 1.05, 5.4), middle = SIMD3<Float>(0, 0.80, 0)
        private static let fieldOfView: Float = 20

        func attach(to view: ARView) {
            self.view = view
            let anchor = AnchorEntity(world: .zero)
            body.addChild(skin)
            anchor.addChild(body)
            let eye = PerspectiveCamera()
            eye.camera.fieldOfViewInDegrees = Self.fieldOfView
            eye.look(at: middle, from: camera, relativeTo: nil)
            anchor.addChild(eye)
            for (intensity, from) in [(Float(3000), SIMD3<Float>(-2.2, 2.4, 2.6)), (600, SIMD3<Float>(3, 0.6, 2))] {
                let light = DirectionalLight()
                light.light.intensity = intensity
                if intensity > 1000 { light.shadow = DirectionalLightComponent.Shadow(maximumDistance: 8, depthBias: 3) }
                light.look(at: middle, from: middle + from, relativeTo: nil)
                anchor.addChild(light)
            }
            view.scene.addAnchor(anchor)

            line.fillColor = nil
            line.strokeColor = UIColor.systemBlue.cgColor
            line.lineWidth = 1.5
            line.lineCap = .round
            view.layer.addSublayer(line)

            let pan = UIPanGestureRecognizer(target: self, action: #selector(turn))
            pan.delegate = self
            view.addGestureRecognizer(pan)
            view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tap)))
        }

        func show(_ new: Drawing?, outline older: FigureMesh?) {
            if new != drawing {
                drawing = new
                skin.model = new.flatMap(Self.model)
            }
            if older != outline {
                outline = older
                edges = older.map(Self.edges) ?? []
            }
            drawOutline()
        }

        /// Only sideways drags turn the figure, so the list still scrolls.
        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            guard let pan = gesture as? UIPanGestureRecognizer else { return true }
            let speed = pan.velocity(in: pan.view)
            return abs(speed.x) > abs(speed.y)
        }

        @objc private func turn(_ pan: UIPanGestureRecognizer) {
            angle += Float(pan.translation(in: pan.view).x) * 0.012
            pan.setTranslation(.zero, in: pan.view)
            body.orientation = simd_quatf(angle: angle, axis: [0, 1, 0])
            drawOutline()
        }

        @objc private func tap(_ tap: UITapGestureRecognizer) {
            guard let view, let drawing, let ray = view.ray(through: tap.location(in: view)) else { return }
            let back = body.orientation.inverse
            let from = back.act(ray.origin), along = back.act(ray.direction)
            let mesh = drawing.mesh
            var nearest: (distance: Float, point: Int)?
            for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
                let a = Int(mesh.triangles[t]), p = mesh.positions[a]
                let u = mesh.positions[Int(mesh.triangles[t + 1])] - p, v = mesh.positions[Int(mesh.triangles[t + 2])] - p
                let h = simd_cross(along, v), det = simd_dot(u, h)
                guard abs(det) > 1e-9 else { continue }
                let s = from - p, x = simd_dot(s, h) / det, q = simd_cross(s, u), y = simd_dot(along, q) / det
                let distance = simd_dot(v, q) / det
                guard x >= 0, y >= 0, x + y <= 1, distance > 0, distance < nearest?.distance ?? .infinity else { continue }
                nearest = (distance, a)
            }
            guard let point = nearest?.point else { return }
            let type = drawing.parts[point]
            onTap(FigurePart(type, type.supportsSides ? (mesh.positions[point].x > 0 ? .left : .right) : nil))
        }

        // MARK: Drawing

        /// Grey, from measured at the left of the picture to estimated at the
        /// right, so one part fades into the next.
        private static let grey: SimpleMaterial = {
            var material = SimpleMaterial(color: UIColor(white: 0.62, alpha: 1), roughness: 0.85, isMetallic: false)
            let ramp = UIGraphicsImageRenderer(size: CGSize(width: 64, height: 4)).image { context in
                for x in 0..<64 {
                    UIColor(white: 0.62 + 0.15 * CGFloat(x) / 63, alpha: 1).setFill()
                    context.fill(CGRect(x: x, y: 0, width: 1, height: 4))
                }
            }
            if let picture = ramp.cgImage, let texture = try? TextureResource.generate(from: picture, options: .init(semantic: .color)) {
                material.color = .init(tint: .white, texture: .init(texture))
            }
            return material
        }()

        private static func model(_ drawing: Drawing) -> ModelComponent? {
            let mesh = drawing.mesh
            var descriptor = MeshDescriptor()
            descriptor.positions = MeshBuffer(mesh.positions)
            descriptor.normals = MeshBuffer(mesh.normals)
            descriptor.textureCoordinates = MeshBuffer(shades(drawing).map { SIMD2(0.02 + 0.96 * $0, 0.5) })
            descriptor.primitives = .triangles(mesh.triangles)
            guard let resource = try? MeshResource.generate(from: [descriptor]) else { return nil }
            return ModelComponent(mesh: resource, materials: [grey])
        }

        /// For each point 0 where its part was measured and 1 where it is
        /// estimated, softened where the two meet.
        private static func shades(_ drawing: Drawing) -> [Float] {
            let mesh = drawing.mesh
            var shades = drawing.parts.indices.map { point -> Float in
                let type = drawing.parts[point]
                let side: BodyMeasurementSide = mesh.positions[point].x > 0 ? .left : .right
                return drawing.estimated.contains(FigurePart(type)) || drawing.estimated.contains(FigurePart(type, side)) ? 1 : 0
            }
            guard shades.contains(0), shades.contains(1) else { return shades }
            for _ in 0..<6 {
                var sum = shades, count = [Float](repeating: 1, count: shades.count)
                for t in stride(from: 0, to: mesh.triangles.count, by: 3) {
                    let a = Int(mesh.triangles[t]), b = Int(mesh.triangles[t + 1]), c = Int(mesh.triangles[t + 2])
                    let all = shades[a] + shades[b] + shades[c]
                    for point in [a, b, c] {
                        sum[point] += all - shades[point]
                        count[point] += 2
                    }
                }
                for point in shades.indices { shades[point] = sum[point] / count[point] }
            }
            return shades
        }

        /// Every edge with the two triangles it joins.
        private static func edges(_ mesh: FigureMesh) -> [(a: Int, b: Int, faces: (Int, Int))] {
            var first: [UInt64: Int] = [:], edges: [(a: Int, b: Int, faces: (Int, Int))] = []
            first.reserveCapacity(mesh.triangles.count)
            for face in 0..<mesh.triangles.count / 3 {
                for i in 0..<3 {
                    let p = mesh.triangles[face * 3 + i], q = mesh.triangles[face * 3 + (i + 1) % 3]
                    let key = UInt64(min(p, q)) << 32 | UInt64(max(p, q))
                    if let other = first.removeValue(forKey: key) { edges.append((Int(p), Int(q), (other, face))) } else { first[key] = face }
                }
            }
            return edges
        }

        /// The older body as a line where its skin turns away from the viewer.
        /// It is drawn over the picture, so a body that was smaller still shows.
        private func drawOutline() {
            guard let view, let mesh = outline, view.bounds.height > 0 else { line.path = nil; return }
            let turn = simd_quatf(angle: angle, axis: [0, 1, 0]), eye = turn.inverse.act(camera)
            let towards = (0..<mesh.triangles.count / 3).map { face -> Bool in
                let a = mesh.positions[Int(mesh.triangles[face * 3])]
                let b = mesh.positions[Int(mesh.triangles[face * 3 + 1])], c = mesh.positions[Int(mesh.triangles[face * 3 + 2])]
                return simd_dot(simd_cross(b - a, c - a), eye - a) > 0
            }
            let forward = simd_normalize(middle - camera), right = simd_normalize(simd_cross(forward, [0, 1, 0]))
            let up = simd_cross(right, forward), size = view.bounds.size
            // `ARView` applies the field of view to the picture's height.
            let zoom = Float(size.height) / 2 / tan(Self.fieldOfView * .pi / 360)
            func place(_ i: Int) -> CGPoint {
                let p = turn.act(mesh.positions[i]) - camera, depth = simd_dot(p, forward)
                return CGPoint(x: size.width / 2 + CGFloat(simd_dot(p, right) / depth * zoom),
                               y: size.height / 2 - CGFloat(simd_dot(p, up) / depth * zoom))
            }
            let path = CGMutablePath()
            for edge in edges where towards[edge.faces.0] != towards[edge.faces.1] {
                path.move(to: place(edge.a))
                path.addLine(to: place(edge.b))
            }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            line.frame = view.bounds
            line.path = path
            CATransaction.commit()
        }
    }
}
