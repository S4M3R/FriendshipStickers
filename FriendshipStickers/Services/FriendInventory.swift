import Foundation
import Observation
import SwiftData
import UIKit

/// What each (fake) friend has collected, so the book can show who else collects a sticker
/// and who has a spare to trade. No schema: holdings are derived deterministically from
/// friend id + catalog id (stable across launches), plus trade adjustments kept in UserDefaults.
@Observable
final class FriendInventory {
    static let shared = FriendInventory()

    struct Holder: Identifiable {
        let id: UUID
        let name: String
        let image: UIImage
        let count: Int
        var hasSpare: Bool { count >= 2 }
    }

    private struct Person {
        let id: UUID
        let name: String
        let image: UIImage
    }

    private var people: [Person] = []
    /// collectibleKey -> friendID -> count (adjustments applied).
    private var table: [UUID: [UUID: Int]] = [:]
    private var signature = ""
    private var adjustments: [String: Int] = [:]
    private static let defaultsKey = "friendInventory.adjustments.v1"

    init() {
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey),
           let saved = try? JSONDecoder().decode([String: Int].self, from: data) {
            adjustments = saved
        }
    }

    // MARK: Loading

    /// Cheap to call often: rebuilds only when the friends or catalog changed (e.g. demo reset).
    func loadIfNeeded(_ context: ModelContext) {
        let friendCount = (try? context.fetchCount(FetchDescriptor<Friend>())) ?? 0
        let catalogCount = (try? context.fetchCount(FetchDescriptor<Sticker>(predicate: #Predicate { $0.isCatalog }))) ?? 0
        let sig = "\(friendCount)-\(catalogCount)"
        guard sig != signature else { return }
        signature = sig
        reload(context)
    }

    func reload(_ context: ModelContext) {
        let sponsors = SponsorSeed.sponsorNames
        let friends = ((try? context.fetch(FetchDescriptor<Friend>())) ?? [])
            .filter { !$0.isMe && !sponsors.contains($0.name) }
            .sorted { $0.id.uuidString < $1.id.uuidString }
        let catalog = (try? context.fetch(FetchDescriptor<Sticker>(predicate: #Predicate { $0.isCatalog }))) ?? []
        people = friends.map { Person(id: $0.id, name: $0.name, image: $0.avatarImage) }
        let entries = catalog.map { ($0.id, $0.creatorID) }
        rebuild(entries)
    }

    private var lastEntries: [(UUID, UUID?)] = []

    private func rebuild(_ entries: [(UUID, UUID?)]) {
        lastEntries = entries
        var t: [UUID: [UUID: Int]] = [:]
        for (key, creator) in entries {
            // A friend doesn't "collect" their own creations.
            let eligible = people.filter { $0.id != creator }
            guard !eligible.isEmpty else { continue }
            var counts: [UUID: Int] = [:]
            for p in eligible { counts[p.id] = Self.baseCount(friend: p.id, key: key) }
            // Make most stickers tradeable: someone has a spare.
            if !counts.values.contains(where: { $0 >= 2 }), Self.unit(key, nil, "guarantee") < 0.85 {
                let i = min(eligible.count - 1, Int(Self.unit(key, nil, "who") * Double(eligible.count)))
                counts[eligible[i].id] = 2
            }
            for (fid, base) in counts {
                let n = max(0, base + (adjustments[Self.adjKey(fid, key)] ?? 0))
                if n > 0 { t[key, default: [:]][fid] = n }
            }
        }
        // Stickers friends received from you that aren't in the base table.
        for (k, delta) in adjustments where delta > 0 {
            let parts = k.split(separator: "|")
            guard parts.count == 2, let fid = UUID(uuidString: String(parts[0])),
                  let key = UUID(uuidString: String(parts[1])), t[key]?[fid] == nil,
                  people.contains(where: { $0.id == fid }) else { continue }
            t[key, default: [:]][fid] = delta
        }
        table = t
    }

    // MARK: Queries

    func count(friend: UUID, key: UUID) -> Int { table[key]?[friend] ?? 0 }

    /// Friends who hold this sticker, spares first.
    func holders(of key: UUID) -> [Holder] {
        guard let row = table[key] else { return [] }
        return people.compactMap { p in
            guard let n = row[p.id], n > 0 else { return nil }
            return Holder(id: p.id, name: p.name, image: p.image, count: n)
        }
        .sorted { ($0.count, $1.name) > ($1.count, $0.name) }
    }

    func spareHolders(of key: UUID) -> [Holder] { holders(of: key).filter(\.hasSpare) }

    // MARK: Trades

    /// The friend gives one `received` and gains one `given`.
    func recordTrade(friend: UUID, gave given: UUID, received: UUID) {
        adjustments[Self.adjKey(friend, received), default: 0] -= 1
        adjustments[Self.adjKey(friend, given), default: 0] += 1
        if let data = try? JSONEncoder().encode(adjustments) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
        rebuild(lastEntries)
    }

    // MARK: Helpers

    /// "Maya", "Maya and Theo", "Maya, Theo and 2 others".
    static func nameList(_ names: [String], shown: Int = 2) -> String {
        switch names.count {
        case 0: return ""
        case 1: return names[0]
        case 2: return "\(names[0]) and \(names[1])"
        default:
            let rest = names.count - shown
            let head = names.prefix(shown).joined(separator: ", ")
            return rest == 1 && shown + 1 == names.count
                ? "\(head) and \(names[shown])"
                : "\(head) and \(rest) others"
        }
    }

    private static func adjKey(_ friend: UUID, _ key: UUID) -> String { "\(friend.uuidString)|\(key.uuidString)" }

    private static func baseCount(friend: UUID, key: UUID) -> Int {
        let pHold = 0.35 + 0.25 * unit(friend, nil, "share")
        guard unit(friend, key, "hold") < pHold else { return 0 }
        guard unit(friend, key, "spare") < 0.25 else { return 1 }
        return unit(friend, key, "n") < 0.65 ? 2 : 3
    }

    /// Stable 0..<1 from FNV-1a (Swift's Hasher is reseeded per launch).
    private static func unit(_ a: UUID, _ b: UUID?, _ salt: String) -> Double {
        var h: UInt64 = 0xcbf29ce484222325
        for byte in (a.uuidString + (b?.uuidString ?? "") + salt).utf8 {
            h ^= UInt64(byte)
            h = h &* 0x100000001b3
        }
        // Mix to spread low bits.
        h ^= h >> 33
        h = h &* 0xff51afd7ed558ccd
        h ^= h >> 33
        return Double(h >> 11) / Double(1 << 53)
    }
}
