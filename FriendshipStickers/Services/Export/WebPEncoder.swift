import Foundation

/// Minimal pure-Swift WebP encoder (lossless VP8L bitstream over a quantized palette).
/// ImageIO can't write WebP on iOS, and WhatsApp sticker packs require it.
/// Pipeline: median-cut palette (color-indexing transform) → LZ77 + Huffman coding.
enum WebPEncoder {
    /// Encodes non-premultiplied RGBA pixels. Tries progressively smaller palettes
    /// until the file fits in `maxBytes`. Returns nil if it never fits.
    static func encode(rgba: [UInt8], width: Int, height: Int, maxBytes: Int = .max) -> Data? {
        precondition(rgba.count == width * height * 4)
        for colors in [256, 160, 96, 64, 40, 24] {
            let data = encode(rgba: rgba, width: width, height: height, colors: colors)
            if data.count <= maxBytes { return data }
        }
        return nil
    }

    static func encode(rgba: [UInt8], width: Int, height: Int, colors: Int) -> Data {
        let quantized = PaletteQuantizer(rgba: rgba, pixelCount: width * height, maxColors: colors)
        var palette = quantized.palette
        // ≤16 colors would switch the decoder to pixel bundling; pad to avoid it.
        while palette.count < 17 { palette.append(0) }

        var w = VP8LBitWriter(capacity: width * height / 2)
        w.write(0x2f, 8)
        w.write(width - 1, 14)
        w.write(height - 1, 14)
        w.write(1, 1)               // alpha is used
        w.write(0, 3)               // version

        // Color-indexing transform with the palette as a delta-coded 1-row image.
        w.write(1, 1)
        w.write(3, 2)
        w.write(palette.count - 1, 8)
        var deltas: [UInt32] = []
        var previous: UInt32 = 0
        for color in palette {
            deltas.append(subtractPixels(color, previous))
            previous = color
        }
        writeImageData(literals: deltas.map { Token.literal($0) }, width: palette.count, to: &w, isMainImage: false)
        w.write(0, 1)               // no more transforms

        // Main image: palette index in the green channel.
        let tokens = lz77(quantized.indices, width: width)
        writeImageData(literals: tokens, width: width, to: &w, isMainImage: true)

        return riff(w.finish())
    }

    // MARK: Tokens

    private enum Token {
        case literal(UInt32)                      // ARGB
        case copy(length: Int, distanceCode: Int)
    }

    private static func lz77(_ indices: [UInt8], width: Int) -> [Token] {
        let n = indices.count
        var tokens: [Token] = []
        tokens.reserveCapacity(n / 4)
        let hashBits = 16
        var head = [Int32](repeating: -1, count: 1 << hashBits)
        var chain = [Int32](repeating: -1, count: n)
        let maxLength = 4096, maxDistance = (1 << 20) - 121, maxDepth = 24

        indices.withUnsafeBufferPointer { px in
            @inline(__always) func hash(_ i: Int) -> Int {
                let v = UInt32(px[i]) | UInt32(px[i + 1]) << 8 | UInt32(px[i + 2]) << 16
                return Int((v &* 2654435761) >> UInt32(32 - hashBits))
            }
            @inline(__always) func insert(_ i: Int) {
                guard i + 2 < n else { return }
                let h = hash(i)
                chain[i] = head[h]
                head[h] = Int32(i)
            }
            @inline(__always) func matchLength(_ a: Int, _ b: Int, _ limit: Int) -> Int {
                var len = 0
                while len < limit && px[a + len] == px[b + len] { len += 1 }
                return len
            }

            var i = 0
            while i < n {
                var bestLength = 0, bestDistance = 0
                let limit = min(maxLength, n - i)
                if limit >= 3 {
                    // Cheap, well-coded candidates first: left pixel and pixel above.
                    for d in [1, width] where d <= i {
                        let len = matchLength(i - d, i, limit)
                        if len > bestLength { bestLength = len; bestDistance = d }
                    }
                    var candidate = Int(head[hash(i)]), depth = 0
                    while candidate >= 0 && depth < maxDepth && bestLength < limit {
                        let d = i - candidate
                        if d > maxDistance { break }
                        if px[candidate + bestLength] == px[i + bestLength] {
                            let len = matchLength(candidate, i, limit)
                            if len > bestLength { bestLength = len; bestDistance = d }
                        }
                        candidate = Int(chain[candidate]); depth += 1
                    }
                }
                if bestLength >= 3 {
                    let code = bestDistance == 1 ? 2 : (bestDistance == width ? 1 : bestDistance + 120)
                    tokens.append(.copy(length: bestLength, distanceCode: code))
                    for j in i..<(i + bestLength) { insert(j) }
                    i += bestLength
                } else {
                    tokens.append(.literal(UInt32(px[i]) << 8))
                    insert(i)
                    i += 1
                }
            }
        }
        return tokens
    }

    // MARK: Entropy coding

    private static func writeImageData(literals tokens: [Token], width: Int, to w: inout VP8LBitWriter, isMainImage: Bool) {
        w.write(0, 1)                       // no color cache
        if isMainImage { w.write(0, 1) }    // no meta prefix codes

        var green = [Int](repeating: 0, count: 256 + 24)
        var red = [Int](repeating: 0, count: 256)
        var blue = [Int](repeating: 0, count: 256)
        var alpha = [Int](repeating: 0, count: 256)
        var distance = [Int](repeating: 0, count: 40)
        for token in tokens {
            switch token {
            case .literal(let argb):
                green[Int((argb >> 8) & 0xff)] += 1
                red[Int((argb >> 16) & 0xff)] += 1
                blue[Int(argb & 0xff)] += 1
                alpha[Int(argb >> 24)] += 1
            case .copy(let length, let distanceCode):
                green[256 + prefix(length).code] += 1
                distance[prefix(distanceCode).code] += 1
            }
        }
        let codes = [green, red, blue, alpha, distance].map { PrefixCode(frequencies: $0, maxLength: 15) }
        for code in codes { code.writeDefinition(to: &w) }

        for token in tokens {
            switch token {
            case .literal(let argb):
                codes[0].write(Int((argb >> 8) & 0xff), to: &w)
                codes[1].write(Int((argb >> 16) & 0xff), to: &w)
                codes[2].write(Int(argb & 0xff), to: &w)
                codes[3].write(Int(argb >> 24), to: &w)
            case .copy(let length, let distanceCode):
                let l = prefix(length)
                codes[0].write(256 + l.code, to: &w)
                w.write(l.extra, l.extraBits)
                let d = prefix(distanceCode)
                codes[4].write(d.code, to: &w)
                w.write(d.extra, d.extraBits)
            }
        }
    }

    /// VP8L prefix coding for lengths and distance codes (value ≥ 1).
    private static func prefix(_ value: Int) -> (code: Int, extraBits: Int, extra: Int) {
        let d = value - 1
        if d < 4 { return (d, 0, 0) }
        let highBit = Int.bitWidth - 1 - d.leadingZeroBitCount
        let second = (d >> (highBit - 1)) & 1
        let extraBits = highBit - 1
        return (2 * highBit + second, extraBits, d & ((1 << extraBits) - 1))
    }

    private static func subtractPixels(_ a: UInt32, _ b: UInt32) -> UInt32 {
        var result: UInt32 = 0
        for shift in stride(from: 0, through: 24, by: 8) {
            let ca = (a >> UInt32(shift)) & 0xff, cb = (b >> UInt32(shift)) & 0xff
            result |= ((ca &- cb) & 0xff) << UInt32(shift)
        }
        return result
    }

    // MARK: Container

    private static func riff(_ bitstream: [UInt8]) -> Data {
        var chunk = bitstream
        let size = chunk.count
        if size % 2 == 1 { chunk.append(0) }
        var data = Data()
        func le32(_ v: Int) { withUnsafeBytes(of: UInt32(v).littleEndian) { data.append(contentsOf: $0) } }
        data.append(contentsOf: Array("RIFF".utf8))
        le32(4 + 8 + chunk.count)
        data.append(contentsOf: Array("WEBPVP8L".utf8))
        le32(size)
        data.append(contentsOf: chunk)
        return data
    }
}
