import Foundation

/// Length-limited canonical Huffman ("prefix") code as used by VP8L.
/// Codes are stored bit-reversed so they can be written LSB-first.
struct PrefixCode {
    let lengths: [Int]
    private let codes: [Int]
    /// A code with a single used symbol is decoded with zero bits.
    private let isSingleSymbol: Bool

    init(frequencies: [Int], maxLength: Int) {
        lengths = PrefixCode.buildLengths(frequencies, maxLength: maxLength)
        isSingleSymbol = lengths.filter { $0 > 0 }.count == 1
        codes = PrefixCode.canonicalCodes(lengths)
    }

    var usedSymbols: [Int] { lengths.indices.filter { lengths[$0] > 0 } }

    func write(_ symbol: Int, to writer: inout VP8LBitWriter) {
        guard !isSingleSymbol else { return }
        writer.write(codes[symbol], lengths[symbol])
    }

    // MARK: Serialization

    private static let codeLengthOrder = [17, 18, 0, 1, 2, 3, 4, 5, 16, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]

    /// Writes the code definition (simple or normal form) into the bitstream.
    func writeDefinition(to w: inout VP8LBitWriter) {
        let used = usedSymbols
        if used.count <= 2 && used.allSatisfy({ $0 < 256 }) {
            w.write(1, 1)                       // simple code
            let symbols = used.isEmpty ? [0] : used
            w.write(symbols.count - 1, 1)
            if symbols[0] < 2 {
                w.write(0, 1); w.write(symbols[0], 1)
            } else {
                w.write(1, 1); w.write(symbols[0], 8)
            }
            if symbols.count == 2 { w.write(symbols[1], 8) }
            return
        }
        w.write(0, 1)                           // normal code
        var clFrequencies = [Int](repeating: 0, count: 19)
        for length in lengths { clFrequencies[length] += 1 }
        let clCode = PrefixCode(frequencies: clFrequencies, maxLength: 7)
        var count = 19
        while count > 4 && clCode.lengths[Self.codeLengthOrder[count - 1]] == 0 { count -= 1 }
        w.write(count - 4, 4)
        for i in 0..<count { w.write(clCode.lengths[Self.codeLengthOrder[i]], 3) }
        w.write(0, 1)                           // max_symbol = alphabet size
        for length in lengths { clCode.write(length, to: &w) }
    }

    // MARK: Construction

    private static func buildLengths(_ frequencies: [Int], maxLength: Int) -> [Int] {
        var freqs = frequencies
        while true {
            let lengths = huffmanLengths(freqs)
            if (lengths.max() ?? 0) <= maxLength { return lengths }
            // Flatten the distribution and retry until the tree is shallow enough.
            freqs = freqs.map { $0 > 0 ? max(1, $0 >> 1) : 0 }
        }
    }

    private static func huffmanLengths(_ freqs: [Int]) -> [Int] {
        var lengths = [Int](repeating: 0, count: freqs.count)
        let symbols = freqs.indices.filter { freqs[$0] > 0 }
        if symbols.isEmpty { return lengths }
        if symbols.count == 1 { lengths[symbols[0]] = 1; return lengths }

        // Nodes: leaves first, then internal nodes. parent[] tracks the tree.
        var weight = symbols.map { freqs[$0] }
        var parent = [Int](repeating: -1, count: symbols.count)
        var active = Array(0..<symbols.count)
        while active.count > 1 {
            active.sort { weight[$0] == weight[$1] ? $0 > $1 : weight[$0] > weight[$1] }
            let a = active.removeLast(), b = active.removeLast()
            let node = weight.count
            weight.append(weight[a] + weight[b])
            parent.append(-1)
            parent[a] = node
            parent[b] = node
            active.append(node)
        }
        for (leaf, symbol) in symbols.enumerated() {
            var depth = 0, node = leaf
            while parent[node] >= 0 { node = parent[node]; depth += 1 }
            lengths[symbol] = depth
        }
        return lengths
    }

    private static func canonicalCodes(_ lengths: [Int]) -> [Int] {
        let maxLength = lengths.max() ?? 0
        var countPerLength = [Int](repeating: 0, count: maxLength + 1)
        for length in lengths where length > 0 { countPerLength[length] += 1 }
        var next = [Int](repeating: 0, count: maxLength + 2)
        var code = 0
        if maxLength > 0 {
            for bits in 1...maxLength {
                code = (code + countPerLength[bits - 1]) << 1
                next[bits] = code
            }
        }
        var codes = [Int](repeating: 0, count: lengths.count)
        for symbol in lengths.indices where lengths[symbol] > 0 {
            let length = lengths[symbol]
            codes[symbol] = reverse(next[length], length)
            next[length] += 1
        }
        return codes
    }

    private static func reverse(_ value: Int, _ bits: Int) -> Int {
        var result = 0, v = value
        for _ in 0..<bits { result = (result << 1) | (v & 1); v >>= 1 }
        return result
    }
}
