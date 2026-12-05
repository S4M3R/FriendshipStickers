import Foundation

/// Median-cut quantizer: RGBA pixels → ≤ `maxColors` palette indices.
/// Index 0 is always fully transparent. Colors are bucketed to 5 bits per channel
/// and alpha to 3 opaque-ish levels, which keeps it fast even in Debug builds.
struct PaletteQuantizer {
    /// Palette as ARGB words.
    let palette: [UInt32]
    /// One palette index per pixel.
    let indices: [UInt8]

    init(rgba: [UInt8], pixelCount: Int, maxColors: Int) {
        let keyCount = 1 << 17
        var histogram = [Int](repeating: 0, count: keyCount)
        var keys = [Int32](repeating: -1, count: pixelCount)
        rgba.withUnsafeBufferPointer { px in
            for i in 0..<pixelCount {
                let level = (Int(px[i * 4 + 3]) + 42) / 85      // 0...3
                guard level > 0 else { continue }
                let key = (Int(px[i * 4]) >> 3) << 12 | (Int(px[i * 4 + 1]) >> 3) << 7
                    | (Int(px[i * 4 + 2]) >> 3) << 2 | (level - 1)
                histogram[key] += 1
                keys[i] = Int32(key)
            }
        }

        var distinct: [Int] = []
        for key in 0..<keyCount where histogram[key] > 0 { distinct.append(key) }

        // Median cut over the distinct keys.
        var boxes: [ArraySlice<Int>] = distinct.isEmpty ? [] : [distinct[...]]
        let target = max(1, maxColors - 1)
        func component(_ key: Int, _ d: Int) -> Int {
            switch d {
            case 0: return (key >> 12) & 31
            case 1: return (key >> 7) & 31
            case 2: return (key >> 2) & 31
            default: return (key & 3) * 12       // weight alpha strongly
            }
        }
        func widest(_ box: ArraySlice<Int>) -> (dim: Int, range: Int) {
            var best = (dim: 0, range: -1)
            for d in 0..<4 {
                var lo = Int.max, hi = Int.min
                for key in box { let c = component(key, d); lo = min(lo, c); hi = max(hi, c) }
                if hi - lo > best.range { best = (d, hi - lo) }
            }
            return best
        }
        while boxes.count < target {
            var pick = -1, pickScore = 0, pickDim = 0
            for (i, box) in boxes.enumerated() where box.count > 1 {
                let w = widest(box)
                let population = box.reduce(0) { $0 + histogram[$1] }
                let score = w.range * Int(Double(population).squareRoot() + 1)
                if score > pickScore { pick = i; pickScore = score; pickDim = w.dim }
            }
            guard pick >= 0 else { break }
            let sorted = boxes[pick].sorted { component($0, pickDim) < component($1, pickDim) }
            let total = sorted.reduce(0) { $0 + histogram[$1] }
            var running = 0, split = 1
            for (i, key) in sorted.enumerated() {
                running += histogram[key]
                if running * 2 >= total { split = max(1, min(sorted.count - 1, i + 1)); break }
            }
            boxes[pick] = sorted[0..<split]
            boxes.append(sorted[split...])
        }

        var lut = [UInt8](repeating: 0, count: keyCount)
        var colors: [UInt32] = [0]
        for box in boxes {
            var r = 0, g = 0, b = 0, a = 0, n = 0
            for key in box {
                let w = histogram[key]
                let expand = { (v: Int) in (v << 3) | (v >> 2) }
                r += expand((key >> 12) & 31) * w
                g += expand((key >> 7) & 31) * w
                b += expand((key >> 2) & 31) * w
                a += [85, 170, 255][key & 3] * w
                n += w
            }
            let index = UInt8(colors.count)
            colors.append(UInt32(a / n) << 24 | UInt32(r / n) << 16 | UInt32(g / n) << 8 | UInt32(b / n))
            for key in box { lut[key] = index }
        }
        palette = colors
        indices = keys.map { $0 < 0 ? 0 : lut[Int($0)] }
    }
}
