import Foundation
import Observation
import UserNotifications

/// Pack credits: spend 1 to get a new pack from the chooser. +1 every 8h, max 3.
/// Accrual is computed lazily from `lastAccrual` (no background work). While full the
/// timer doesn't bank time: spending from full restarts the 8h clock at that moment.
@Observable
final class PackCredits {
    static let shared = PackCredits()

    static let maxCredits = 3
    static let interval: TimeInterval = 8 * 60 * 60

    private enum Key {
        static let balance = "packCredits.balance"
        static let lastAccrual = "packCredits.lastAccrual"
        static let askedNotifications = "packCredits.askedNotifications"
    }
    private static let notificationID = "packCredits.next"
    private let defaults = UserDefaults.standard

    /// Persisted (committed) state; the live values below add elapsed accrual on top.
    private var storedBalance: Int
    private var lastAccrual: Date

    private init() {
        if defaults.object(forKey: Key.balance) == nil {
            // First launch: start full so the demo works out of the box.
            storedBalance = Self.maxCredits
            lastAccrual = .now
            defaults.set(storedBalance, forKey: Key.balance)
            defaults.set(lastAccrual, forKey: Key.lastAccrual)
        } else {
            storedBalance = min(Self.maxCredits, max(0, defaults.integer(forKey: Key.balance)))
            lastAccrual = (defaults.object(forKey: Key.lastAccrual) as? Date) ?? .now
        }
    }

    // MARK: Live values (pure, safe to read in a view body)

    /// Credits available at `date`, including accrual since the last commit.
    func balance(at date: Date) -> Int {
        guard storedBalance < Self.maxCredits else { return Self.maxCredits }
        return min(Self.maxCredits, storedBalance + earned(by: date))
    }

    /// When the next credit lands; nil when full.
    func nextCreditDate(at date: Date) -> Date? {
        guard balance(at: date) < Self.maxCredits else { return nil }
        return lastAccrual.addingTimeInterval(Double(earned(by: date) + 1) * Self.interval)
    }

    var balance: Int { balance(at: .now) }
    var nextCreditDate: Date? { nextCreditDate(at: .now) }
    var canRedeem: Bool { balance > 0 }

    // MARK: Mutations

    /// Spends one credit. False (and nothing changes) when the balance is 0.
    @discardableResult
    func redeem() -> Bool {
        let now = Date.now
        commitAccrual(at: now)
        guard storedBalance > 0 else { return false }
        if storedBalance == Self.maxCredits { lastAccrual = now } // the clock starts when you leave full
        storedBalance -= 1
        save()
        requestNotificationsOnce()
        return true
    }

    /// Demo helper: back to full.
    func refill() {
        storedBalance = Self.maxCredits
        lastAccrual = .now
        save()
    }

    /// Short "5h 12m" / "12m" / "42s" until the next credit, from `date`.
    static func countdown(to target: Date, from date: Date) -> String {
        let secs = max(0, Int(target.timeIntervalSince(date).rounded(.up)))
        if secs < 60 { return "\(secs)s" }
        let mins = (secs + 59) / 60
        let h = mins / 60, m = mins % 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m"
    }

    // MARK: Private

    private func earned(by date: Date) -> Int {
        max(0, Int(date.timeIntervalSince(lastAccrual) / Self.interval))
    }

    private func commitAccrual(at date: Date) {
        guard storedBalance < Self.maxCredits else { return }
        let n = earned(by: date)
        guard n > 0 else { return }
        storedBalance = min(Self.maxCredits, storedBalance + n)
        lastAccrual = storedBalance == Self.maxCredits ? date : lastAccrual.addingTimeInterval(Double(n) * Self.interval)
    }

    private func save() {
        defaults.set(storedBalance, forKey: Key.balance)
        defaults.set(lastAccrual, forKey: Key.lastAccrual)
        scheduleNotification()
    }

    // MARK: Notification ("A new pack credit is ready")

    private func requestNotificationsOnce() {
        guard !defaults.bool(forKey: Key.askedNotifications) else { return }
        defaults.set(true, forKey: Key.askedNotifications)
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            guard granted else { return }
            DispatchQueue.main.async { self?.scheduleNotification() }
        }
    }

    private func scheduleNotification() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
        guard let next = nextCreditDate else { return }
        let content = UNMutableNotificationContent()
        content.title = "Sticky Pals"
        content.body = "A new pack credit is ready 💗"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, next.timeIntervalSinceNow), repeats: false)
        center.add(UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger))
    }
}
