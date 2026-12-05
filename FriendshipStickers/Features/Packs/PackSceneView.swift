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
        view.antialiasingMode = .multisampling2X // 4x was a big GPU cost per pack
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
        /// Perf: TabView keeps the Packs tab alive, so without this every carousel pack kept
        /// rendering at 60fps (and kept device motion running app-wide) on other tabs.
        override func didMoveToWindow() {
            super.didMoveToWindow()
            isPlaying = window != nil
            rendersContinuously = window != nil
            if window == nil { (delegate as? Coordinator)?.stopMotion() }
        }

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
        /// Every wrapper material (outside + lining), for the tear uniforms.
        private var tearMaterials: [SCNMaterial] = []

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
            scene.lightingEnvironment.intensity = 0.9

            // Soft fill so no tilt angle ever leaves the wrapper in shadow.
            let fill = SCNNode()
            fill.light = SCNLight()
            fill.light?.type = .ambient
            fill.light?.intensity = 250
            fill.light?.color = UIColor(Theme.stickerBorder)
            scene.rootNode.addChildNode(fill)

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

            // Inflated from seal to seal; the tear line cuts through the bulge, and the
            // inner skin shows through the torn mouth.
            let sealV = Float(PackWrapperView.crimpHeight / PackWrapperView.height)
            let spec = PillowMesh.Spec(width: W, height: H, puff: 0.26,
                                       puffTopV: sealV, puffBottomV: 1 - sealV)

            // Top strip: keeps everything above the zigzag tear.
            let topGeometry = PillowMesh.cachedGeometry(spec, v0: 0, v1: tearV + zigDepth, rowsPerUnitV: 90)
            let topFront = material(front, keepSide: 1), topBack = material(back, keepSide: 1)
            topGeometry.materials = [topFront, topBack]
            let topNode = SCNNode(geometry: topGeometry)
            topNode.addChildNode(innerSkin(spec, v0: 0, v1: tearV + zigDepth, art: back, keepSide: 1))
            let tearYUnits = (0.5 - tearV) * H
            topHinge.position = SCNVector3(W / 2, tearYUnits, 0)
            topNode.position = SCNVector3(-W / 2, -tearYUnits, 0)
            topHinge.addChildNode(topNode)

            // Body: everything below it.
            let bodyGeometry = PillowMesh.cachedGeometry(spec, v0: tearV - zigDepth, v1: 1)
            let bodyFront = material(front, keepSide: -1), bodyBack = material(back, keepSide: -1)
            bodyGeometry.materials = [bodyFront, bodyBack]
            bodyNode.geometry = bodyGeometry
            bodyNode.addChildNode(innerSkin(spec, v0: tearV - zigDepth, v1: 1, art: back, keepSide: -1))

            tearMaterials += [topFront, topBack, bodyFront, bodyBack]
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

        /// Inward-facing lining (pale foil), only visible through the torn opening.
        private func innerSkin(_ spec: PillowMesh.Spec, v0: Float, v1: Float, art: UIImage?, keepSide: Float) -> SCNNode {
            let geometry = PillowMesh.cachedGeometry(spec, v0: v0, v1: v1, inside: true)
            let lining = material(art, keepSide: keepSide, inside: true)
            tearMaterials.append(lining)
            geometry.materials = [lining, lining]
            return SCNNode(geometry: geometry)
        }

        private func material(_ art: UIImage?, keepSide: Float, inside: Bool = false) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = art
            m.diffuse.mipFilter = .linear
            m.metalness.contents = inside ? 0.55 : 0.04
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
            m.setValue(NSNumber(value: 0), forKey: "rimExtent")
            m.setValue(NSNumber(value: inside ? 1 : 0), forKey: "inside")
            var r: CGFloat = 1, g: CGFloat = 1, b: CGFloat = 1, a: CGFloat = 1
            UIColor(Theme.pinkSoft).getRed(&r, green: &g, blue: &b, alpha: &a)
            m.setValue(NSValue(scnVector3: SCNVector3(Float(r), Float(g), Float(b))), forKey: "liningColor")
            return m
        }

        /// Cuts the silhouette from the art's alpha, splits top/body along a ragged rip
        /// (irregular, not a ruler-straight cut), adds view-angle holo iridescence, and
        /// shows a white torn-foil fringe along the rip wherever it has actually torn
        /// (`rimExtent` sweeps left → right with the finger).
        private static let surfaceShader = """
        #pragma arguments
        float tearV;
        float keepSide;
        float zigDepth;
        float holoStrength;
        float rimExtent;
        float inside;
        float3 liningColor;
        #pragma body
        float2 uv = _surface.diffuseTexcoord;
        if (_surface.diffuse.a < 0.5) { discard_fragment(); }
        float rag = 0.5 * sin(uv.x * 71.0) + 0.3 * sin(uv.x * 197.0 + 1.3)
                  + 0.25 * sin(uv.x * 29.0 + 2.1) + 0.12 * sin(uv.x * 433.0 + 0.7);
        float edge = tearV + rag * zigDepth * 0.45;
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

        if (inside > 0.5) { _surface.diffuse.rgb = liningColor; }

        // Torn-foil fringe: the white layer exposed along the rip, slightly fibrous.
        float fiber = fract(sin(uv.x * 913.0) * 43758.5453);
        if (uv.x < rimExtent && abs(uv.y - edge) < 0.004 + 0.006 * fiber) {
            _surface.diffuse.rgb = mix(_surface.diffuse.rgb, float3(1.0), 0.85);
        }
        """

        // MARK: Updates from SwiftUI

        func apply(_ config: PackSceneView.Config) {
            defer { last = config }
            let previous = last

            let rim: Float = config.torn ? 1.2 : (config.showsTearLine ? Float(config.tearProgress) * 1.08 : 0)
            for m in tearMaterials { m.setValue(NSNumber(value: rim), forKey: "rimExtent") }

            // Peel: while ripping, the strip lifts away from the notch (left) toward you,
            // still attached at the far end, so the rip opens progressively.
            if !config.torn, previous == nil || previous?.tearProgress != config.tearProgress {
                let p = Float(pow(Double(config.tearProgress), 1.3))
                let releasing = config.tearProgress < (previous?.tearProgress ?? 0)
                SCNTransaction.begin()
                SCNTransaction.animationDuration = previous == nil ? 0 : (releasing ? 0.35 : 0.08)
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: releasing ? .easeOut : .linear)
                topHinge.eulerAngles = reduceMotion ? SCNVector3Zero : SCNVector3(-0.35 * p, 0.55 * p, -0.2 * p)
                SCNTransaction.commit()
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
                SCNTransaction.animationDuration = previous == nil ? 0 : (reduceMotion ? 0.25 : 0.5)
                SCNTransaction.animationTimingFunction = CAMediaTimingFunction(name: .easeOut)
                if config.torn {
                    if !reduceMotion {
                        // The last fibers give: the strip is yanked off in the pull direction,
                        // tumbling up and toward the camera.
                        topHinge.eulerAngles = SCNVector3(-1.3, 1.1, -0.7)
                        topHinge.position.x += 1.6
                        topHinge.position.y += 2.6
                        topHinge.position.z += 1.2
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
