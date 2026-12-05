import SceneKit
import simd

/// Builds the puffy foil-pack geometry: a front and a back surface that meet at the
/// perimeter, inflated like a sealed pillow pack from one crimp seal to the other.
/// The seals are pressed flat but carry real ridges so light catches the crimp.
/// `inside: true` builds the inner skin (slightly smaller, facing inward) that shows
/// through the mouth once the pack is torn open.
///
/// Coordinates: x right, y up, z toward the camera, in scene units.
/// UVs: u 0→1 left→right, v 0→1 top→bottom (matches the wrapper art image).
/// Each geometry has two elements → two materials: [front, back].
enum PillowMesh {
    struct Spec {
        var width: Float
        var height: Float
        /// Max bulge of each face, in scene units.
        var puff: Float
        /// v where the bulge starts (bottom of the top seal) and ends (top of the bottom seal).
        var puffTopV: Float
        var puffBottomV: Float
        /// Amplitude of the little wrinkles near the seals, in scene units.
        var wrinkle: Float = 0.008
        /// Height of the pressed ridges on the crimp seals, and how many across.
        var ridge: Float = 0.007
        var ridges: Float = 36
    }

    /// Mesh for the slice of the pack between `v0` and `v1` (0 = top edge, 1 = bottom edge).
    static func geometry(_ spec: Spec, v0: Float, v1: Float, cols: Int = 72, rowsPerUnitV: Float = 90,
                         inside: Bool = false) -> SCNGeometry {
        let rows = max(2, Int(((v1 - v0) * rowsPerUnitV).rounded(.up)))
        let stride = cols + 1

        var positions: [SCNVector3] = []
        var normals: [SCNVector3] = []
        var uvs: [CGPoint] = []
        positions.reserveCapacity(stride * (rows + 1) * 2)

        // Front then back, same grid.
        for side in [Float(1), Float(-1)] {
            for r in 0...rows {
                let v = v0 + (v1 - v0) * Float(r) / Float(rows)
                for c in 0...cols {
                    let u = Float(c) / Float(cols)
                    let z = height(spec, u, v) * (inside ? 0.96 : 1)
                    let x = (u - 0.5) * spec.width
                    let y = (0.5 - v) * spec.height
                    positions.append(SCNVector3(x, y, z * side))

                    // Normal from central differences (in scene units).
                    let e: Float = 0.002
                    let dzdu = (height(spec, u + e, v) - height(spec, u - e, v)) / (2 * e)
                    let dzdv = (height(spec, u, v + e) - height(spec, u, v - e)) / (2 * e)
                    let dzdx = dzdu / spec.width
                    let dzdy = -dzdv / spec.height // v grows downward, y grows upward
                    var n = simd_normalize(SIMD3<Float>(-dzdx * side, -dzdy * side, side))
                    if inside { n = -n }
                    normals.append(SCNVector3(n.x, n.y, n.z))

                    // Back face is seen mirrored, so flip u to keep its art readable.
                    uvs.append(CGPoint(x: CGFloat(side > 0 ? u : 1 - u), y: CGFloat(v)))
                }
            }
        }

        let backOffset = UInt32(stride * (rows + 1))
        var front: [UInt32] = []
        var back: [UInt32] = []
        front.reserveCapacity(cols * rows * 6)
        back.reserveCapacity(cols * rows * 6)
        for r in 0..<rows {
            for c in 0..<cols {
                let a = UInt32(r * stride + c)       // top-left
                let b = a + 1                        // top-right
                let d = a + UInt32(stride)           // bottom-left
                let e = d + 1                        // bottom-right
                let outward: [UInt32] = [a, d, b, b, d, e]                       // CCW seen from +z
                let backward: [UInt32] = [a, b, d, b, e, d].map { $0 + backOffset } // CCW seen from -z
                // The inner skin faces the other way on both sides.
                front += inside ? [a, b, d, b, e, d] : outward
                back += inside ? [a, d, b, b, d, e].map { $0 + backOffset } : backward
            }
        }

        let geometry = SCNGeometry(
            sources: [
                SCNGeometrySource(vertices: positions),
                SCNGeometrySource(normals: normals),
                SCNGeometrySource(textureCoordinates: uvs),
            ],
            elements: [
                SCNGeometryElement(indices: front, primitiveType: .triangles),
                SCNGeometryElement(indices: back, primitiveType: .triangles),
            ])
        return geometry
    }

    /// Bulge of one face at (u, v): ridged-flat on the seals, `puff` in the middle.
    static func height(_ spec: Spec, _ u: Float, _ v: Float) -> Float {
        let u = min(1, max(0, u))
        guard v > spec.puffTopV, v < spec.puffBottomV else {
            // Pressed crimp: fine vertical ridges.
            return spec.ridge * (0.5 + 0.5 * cos(u * 2 * .pi * spec.ridges))
        }
        let t = (v - spec.puffTopV) / (spec.puffBottomV - spec.puffTopV)
        // pow < 1 keeps the sides steep and the middle full, like an inflated wrapper.
        let across = pow(sin(.pi * u), 0.42)
        let along = pow(sin(.pi * t), 0.55)
        let base = spec.puff * across * along
        // Wrinkles where the film gets pinched into the seals.
        let nearSeal = exp(-t * 8) + exp(-(1 - t) * 8)
        let wrinkles = spec.wrinkle * sin(u * 2 * .pi * 9 + t * 5) * nearSeal * across
        return max(0, base + wrinkles)
    }

    // MARK: - Cache (perf)

    private static var cache: [String: SCNGeometry] = [:]

    /// Same mesh as `geometry(...)`, built once per parameter set. Every pack uses identical
    /// specs, so each new SCNView gets a shallow copy (shared vertex buffers, own materials)
    /// instead of regenerating ~10k vertices + normals on the main thread.
    static func cachedGeometry(_ spec: Spec, v0: Float, v1: Float, cols: Int = 72, rowsPerUnitV: Float = 90,
                               inside: Bool = false) -> SCNGeometry {
        let key = "\(spec)|\(v0)|\(v1)|\(cols)|\(rowsPerUnitV)|\(inside)"
        let base: SCNGeometry
        if let hit = cache[key] {
            base = hit
        } else {
            base = geometry(spec, v0: v0, v1: v1, cols: cols, rowsPerUnitV: rowsPerUnitV, inside: inside)
            cache[key] = base
        }
        // swiftlint:disable:next force_cast
        return base.copy() as! SCNGeometry
    }
}
