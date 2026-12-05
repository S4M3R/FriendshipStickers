import Foundation

/// Races `operation` against a timer. Returns nil if the timer wins (the operation task is cancelled).
/// URLSession honors cancellation, so network steps stop promptly.
func withTimeout<T: Sendable>(seconds: Double, _ operation: @escaping @Sendable () async -> T?) async -> T? {
    guard seconds > 0 else { return nil }
    return await withTaskGroup(of: T?.self) { group in
        group.addTask { await operation() }
        group.addTask {
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            return nil
        }
        let first = await group.next() ?? nil
        group.cancelAll()
        return first
    }
}
