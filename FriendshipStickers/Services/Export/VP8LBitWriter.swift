import Foundation

/// LSB-first bit writer for the WebP lossless (VP8L) bitstream.
struct VP8LBitWriter {
    private(set) var bytes: [UInt8] = []
    private var accumulator: UInt64 = 0
    private var used = 0

    init(capacity: Int = 0) { bytes.reserveCapacity(capacity) }

    mutating func write(_ value: Int, _ bitCount: Int) {
        guard bitCount > 0 else { return }
        let mask = (UInt64(1) << UInt64(bitCount)) - 1
        accumulator |= (UInt64(truncatingIfNeeded: value) & mask) << UInt64(used)
        used += bitCount
        while used >= 8 {
            bytes.append(UInt8(truncatingIfNeeded: accumulator))
            accumulator >>= 8
            used -= 8
        }
    }

    mutating func finish() -> [UInt8] {
        if used > 0 {
            bytes.append(UInt8(truncatingIfNeeded: accumulator))
            accumulator = 0
            used = 0
        }
        return bytes
    }
}
