import SceneKit
import SwiftUI

/// SceneKit renderer behind `Pack3DView`: a puffy, glossy, holo-foil pack mesh textured
/// with `PackWrapperView` art. Follows device tilt (idle sway on the simulator), and
/// plays the shake / tear / drop beats of the opening sequence in real 3D.
///
/// The camera is fitted so 1 scene unit = 100pt at the pack's depth, so the pack renders
/// at exactly `PackWrapperView.width × height` points like the flat wrapper did.
struct PackSceneView: UIViewRepresentable {
    struct Config: Equatable {
        var fromFriend: String
        var count: Int
        var cover: UIImage? = nil
        var showsTearLine = false
        var tearProgress: CGFloat = 0
        var shake: Double = 0
        var torn = false
        var bodyGone = false
        var bobs = true
        /// Desyncs idle motion between packs shown side by side.
        var phase: Double = 0
    }

    var config: Config
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> FittedSCNView {
        let view = FittedSCNView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 60
        view.rendersContinuously = true
        view.isUserInteractionEnabled = false
        context.coordinator.build(config: config)
        view.scene = context.coordinator.scene
        view.pointOfView = context.coordinator.cameraNode
        view.delegate = context.coordinator
        view.isPlaying = true
        return view
    }

    func updateUIView(_ view: FittedSCNView, context: Context) {
        context.coordinator.reduceMotion = reduceMotion
        context.coordinator.apply(config)
    }

    static func dismantleUIView(_ view: FittedSCNView, coordinator: Coordinator) {
        view.isPlaying = false
        coordinator.stopMotion()
    }

    // MARK: - View

    /// Keeps the camera distance such that 100pt on screen = 1 unit at z = 0.
    final class FittedSCNView: SCNView {
        override func layoutSubviews() {
            super.layoutSubviews()
            guard let cameraNode = pointOfView, let camera = cameraNode.camera, bounds.height > 0 else { return }
            let visibleHeight = Float(bounds.height / Coordinator.pointsPerUnit)
            let fov = Float(camera.fieldOfView) * .pi / 180
            cameraNode.position = SCNVector3(0, 0, visibleHeight / (2 * tan(fov / 2)))
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, SCNSceneRendererDelegate {
        static let pointsPerUnit: CGFloat = 100

        let scene = SCNScene()
        let cameraNode = SCNNode()
        /// Render loop drives this one: tilt + bob.
        private let tiltNode = SCNNode()
        /// Shake beats.
        private let shakeNode = SCNNode()
        /// Top strip hangs from a hinge at the right end of the tear line.
        private let topHinge = SCNNode()
        private let bodyNode = SCNNode()
        private var frontMaterials: [SCNMaterial] = []

        var reduceMotion = false
        private var last: PackSceneView.Config?
        private var startTime: TimeInterval?
        private var yaw: Float = 0
        private var pitch: Float = 0
        private var motionStarted = false

        private var W: Float { Float(PackWrapperView.width / Self.pointsPerUnit) }
        private var H: Float { Float(PackWrapperView.height / Self.pointsPerUnit) }
        private var tearV: Float { Float(PackWrapperView.tearY / PackWrapperView.height) }
        private let zigDepth: Float = 0.025

        // MARK: Build

        @MainActor
        func build(config: PackSceneView.Config) {
            let camera = SCNCamera()
            camera.fieldOfView = 24
            camera.projectionDirection = .vertical
            camera.zNear = 0.1
            camera.zFar = 200
            camera.wantsHDR = false
            cameraNode.camera = camera
            cameraNode.position = SCNVector3(0, 0, 12)
            scene.rootNode.addChildNode(cameraNode)

            scene.lightingEnvironment.contents = PackStudioEnvironment.image
            scene.lightingEnvironment.intensity = 0.75

            let key = SCNNode()
            key.light = SCNLight()
            key.light?.type = .directional
            key.light?.intensity = 420
            key.light?.color = UIColor(Theme.stickerBorder)
            key.eulerAngles = SCNVector3(-0.55, -0.45, 0)
            scene.rootNode.addChildNode(key)

            let front = Self.renderArt(PackWrapperView(fromFriend: config.fromFriend, count: config.count, cover: config.cover,
                                                       showsTearLine: config.showsTearLine, animatesSheen: false))
            let back = Self.renderArt(PackWrapperView(fromFriend: config.fromFriend, count: config.count,
                                                      animatesSheen: false, showsContent: false))

            let spec = PillowMesh.Spec(width: W, height: H, puff: 0.26,
                                       puffTopV: tearV + 0.02,
                                       puffBottomV: Float(1 - PackWrapperView.crimpHeight / PackWrapperView.height))

            // Top strip: keeps everything above the zigzag tear.
            let topGeometry = PillowMesh.geometry(spec, v0: 0, v1: tearV + zigDepth, rowsPerUnitV: 90)
            let topFront = material(front, keepSide: 1), topBack = material(back, keepSide: 1)
            topGeometry.materials = [topFront, topBack]
            let topNode = SCNNode(geometry: topGeometry)
            let tearYUnits = (0.5 - tearV) * H
            topHinge.position = SCNVector3(W / 2, tearYUnits, 0)
            topNode.position = SCNVector3(-W / 2, -tearYUnits, 0)
            topHinge.addChildNode(topNode)

            // Body: everything below it.
            let bodyGeometry = PillowMesh.geometry(spec, v0: tearV - zigDepth, v1: 1)
            let bodyFront = material(front, keepSide: -1), bodyBack = material(back, keepSide: -1)
            bodyGeometry.materials = [bodyFront, bodyBack]
            bodyNode.geometry = bodyGeometry

            frontMaterials = [topFront, bodyFront]
            shakeNode.addChildNode(topHinge)
            shakeNode.addChildNode(bodyNode)
            tiltNode.addChildNode(shakeNode)
            scene.rootNode.addChildNode(tiltNode)
            apply(config)
        }

        @MainActor
        private static func renderArt(_ view: PackWrapperView) -> UIImage? {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 3
            renderer.isOpaque = false
            return renderer.uiImage
        }

        private func material(_ art: UIImage?, keepSide: Float) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = art
            m.diffuse.mipFilter = .linear
            m.metalness.contents = 0.04
            m.roughness.contents = 0.32
            m.clearCoat.contents = 0.55
            m.clearCoatRoughness.contents = 0.05
            m.isDoubleSided = false
            m.blendMode = .replace
            m.writesToDepthBuffer = true
            m.shaderModifiers = [.surface: Self.surfaceShader]
            m.setValue(NSNumber(value: tearV), forKey: "tearV")
            m.setValue(NSNumber(value: keepSide), forKey: "keepSide")
            m.setValue(NSNumber(value: zigDepth), forKey: "zigDepth")
            m.setValue(NSNumber(value: 0.45), forKey: "holoStrength")
            m.setValue(NSNumber(value: 0), forKey: "tearProgress")
            m.setValue(NSNumber(value: 0), forKey: "showProgress")
            let lineInset = Float(18 / PackWrapperView.width)
            m.setValue(NSNumber(value: lineInset), forKey: "lineStartU")
            m.setValue(NSNumber(value: 1 - lineInset), forKey: "lineEndU")
            return m
        }

        /// Cuts the silhouette from the art's alpha, splits top/body along a zigzag tear,
        /// adds view-angle holo iridescence, and draws the white tear-progress line.
        private static let surfaceShader = """
        #pragma arguments
        float tearV;
        float keepSide;
        float zigDepth;
        float holoStrength;
        float tearProgress;
        float showProgress;
        float lineStartU;
        float lineEndU;
        #pragma body
        float2 uv = _surface.diffuseTexcoord;
        if (_surface.diffuse.a < 0.5) { discard_fragment(); }
        float zig = abs(fract(uv.x * 22.0) - 0.5) * 2.0;
        float edge = tearV + (zig - 0.5) * zigDepth;
        if (keepSide > 0.5 && uv.y > edge) { discard_fragment(); }
        if (keepSide < -0.5 && uv.y < edge) { discard_fragment(); }

        float3 n = normalize(_surface.normal);
        float3 v = normalize(_surface.view);
        float ndv = clamp(dot(n, v), 0.0, 1.0);
        float band = ndv * 1.7 + uv.x * 0.8 + uv.y * 0.45;
        float3 holo = 0.5 + 0.5 * cos(6.28318 * (band + float3(0.0, 0.33, 0.67)));
        holo = mix(holo, float3(1.0), 0.3);
        float fresnel = pow(1.0 - ndv, 2.0);
        _surface.diffuse.rgb = mix(_surface.diffuse.rgb, _surface.diffuse.rgb * holo * 1.1,
                                   holoStrength * (0.5 + 0.5 * fresnel));

        if (showProgress > 0.5 && abs(uv.y - tearV) < 0.0045
            && uv.x > lineStartU && uv.x < mix(lineStartU, lineEndU, tearProgress)) {
            _surface.diffuse = float4(1.0, 1.0, 1.0, 1.0);
        }
        """

        // MARK: Updates from SwiftUI

        func apply(_ config: PackSceneView.Config) {
            defer { last = config }
            let previous = last

            for m in frontMaterials {
                m.setValue(NSNumber(value: Float(config.tearProgress)), forKey: "tearProgress")
                m.setValue(NSNumber(value: config.showsTearLine && !config.torn ? 1 : 0), forKey: "showProgress")
            }

            if previous == nil || previous?.shake != config.shake {
                SCNTransaction.begin()
                SCNTransaction.animationDuration = previous == nil ? 0 : 0.06
                let radians = Float(config.shake * .pi / 180)
                shakeNode.eulerAngles = SCNVector3(0, 0, radians)
                shakeNode.position = SCNVector3(Float(config.shake * 1.5) / Float(Self.pointsPerUnit), 0, 0)
                SCNTransaction.commit()
            }

            if config.torn != (previous?.torn ?? false) {
                SCNTransaction.begin()
                SCNTransaction.animationDuration = previous == nil ? 0 : (reduceMotion ? 0.25 : 0.6)
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
                if config.torn {
                    if !reduceMotion {
                        // Rips off the hinge, tumbles up and toward the camera.
                        topHinge.eulerAngles = SCNVector3(0.7, 0.5, -0.26)
                        topHinge.position.x -= 0.4
                        topHinge.position.y += 3.0
                        topHinge.position.z += 0.8
                    }
                    topHinge.opacity = 0
                }
                SCNTransaction.commit()
            }

            if config.bodyGone != (previous?.bodyGone ?? false) {
                SCNTransaction.begin()
                SCNTransaction.animationDuration = previous == nil ? 0 : 0.35
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeIn)
                if config.bodyGone {
                    if !reduceMotion {
                        bodyNode.position.y -= 5.2
                        bodyNode.eulerAngles.x = -0.4
                    }
                    bodyNode.opacity = 0
                }
                SCNTransaction.commit()
            }
        }

        // MARK: Render loop

        func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
            if !motionStarted {
                motionStarted = true
                DispatchQueue.main.async { MotionManager.shared.start() }
            }
            if startTime == nil { startTime = time }
            let t = Float(time - (startTime ?? time)) + Float(last?.phase ?? 0)

            var targetYaw: Float = 0
            var targetPitch: Float = 0
            let motion = MotionManager.shared
            if !reduceMotion {
                if motion.isActive {
                    targetYaw = Float(motion.tilt.width) * 0.45
                    targetPitch = Float(motion.tilt.height) * 0.32
                } else {
                    // No gyro (simulator): slow showroom sway.
                    targetYaw = sin(t * 0.9) * 0.3
                    targetPitch = sin(t * 0.63) * 0.1
                }
            }
            yaw += (targetYaw - yaw) * 0.12
            pitch += (targetPitch - pitch) * 0.12

            let bob: Float = (last?.bobs ?? false) && !reduceMotion ? sin(t * 2 * .pi / 3.2) * 0.05 : 0
            tiltNode.eulerAngles = SCNVector3(pitch, yaw, 0)
            tiltNode.position = SCNVector3(0, bob, 0)
        }

        func stopMotion() {
            guard motionStarted else { return }
            motionStarted = false
            MotionManager.shared.stop()
        }
    }
}
