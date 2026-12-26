import RealityKit
import SwiftUI

/// Shows the drawn body. All the shape work is in `BodyFigure/`; this only
/// displays the triangles, lights them and turns them.
struct FigureSceneView: UIViewRepresentable {
    let sizes: FigureSizes
    /// Degrees, 0 facing the viewer.
    let angle: Double
    /// Called with how long a redraw took, in milliseconds.
    let onRedraw: (Double) -> Void

    /// Almanac's canvas colours (`DesignSystem.swift`).
    private static func canvas(_ scheme: ColorScheme) -> UIColor {
        scheme == .dark
            ? UIColor(red: 0x0B / 255, green: 0x0B / 255, blue: 0x0C / 255, alpha: 1)
            : UIColor(red: 0xFC / 255, green: 0xFC / 255, blue: 0xFA / 255, alpha: 1)
    }

    @MainActor
    final class Coordinator {
        let body = Entity()
        let skin = ModelEntity()
        var drawn: FigureSizes?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .nonAR, automaticallyConfigureSession: false)

        let anchor = AnchorEntity(world: .zero)
        let body = context.coordinator.body
        body.addChild(context.coordinator.skin)
        anchor.addChild(body)

        let middle = SIMD3<Float>(0, 0.765, 0)
        let camera = PerspectiveCamera()
        camera.camera.fieldOfViewInDegrees = 20
        camera.look(at: middle, from: middle + [0, 0.25, 4.8], relativeTo: nil)
        anchor.addChild(camera)

        let key = DirectionalLight()
        key.light.intensity = 3000
        key.shadow = DirectionalLightComponent.Shadow(maximumDistance: 8, depthBias: 3)
        key.look(at: middle, from: middle + [-2.2, 2.4, 2.6], relativeTo: nil)
        anchor.addChild(key)
        let fill = DirectionalLight()
        fill.light.intensity = 600
        fill.look(at: middle, from: middle + [3, 0.6, 2], relativeTo: nil)
        anchor.addChild(fill)

        view.scene.addAnchor(anchor)
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {
        // Set here, not once: `ARView` does not follow light and dark by itself.
        view.environment.background = .color(Self.canvas(context.environment.colorScheme))
        let coordinator = context.coordinator
        coordinator.body.orientation = simd_quatf(angle: Float(angle * .pi / 180), axis: [0, 1, 0])
        guard coordinator.drawn != sizes else { return }
        let started = CACurrentMediaTime()
        guard let figure = Self.figure.mesh(sizes) else { return }
        coordinator.skin.model = ModelComponent(mesh: Self.mesh(figure), materials: [Self.grey])
        let took = (CACurrentMediaTime() - started) * 1000
        coordinator.drawn = sizes
        DispatchQueue.main.async { onRedraw(took) }
    }

    /// The file is part of the app, so a missing or damaged one is a build
    /// mistake that a throwaway app should stop on.
    private static let figure = try! FigureBody(
        data: Data(contentsOf: Bundle.main.url(forResource: "figure-body", withExtension: "dat")!))

    private static let grey = SimpleMaterial(color: UIColor(white: 0.62, alpha: 1), roughness: 0.85, isMetallic: false)

    private static func mesh(_ figure: FigureMesh) -> MeshResource {
        var descriptor = MeshDescriptor()
        descriptor.positions = MeshBuffer(figure.positions)
        descriptor.normals = MeshBuffer(figure.normals)
        descriptor.primitives = .triangles(figure.triangles)
        // The builder's own tests cover the triangles; if this ever throws, a
        // throwaway app should stop and say so.
        return try! MeshResource.generate(from: [descriptor])
    }
}
