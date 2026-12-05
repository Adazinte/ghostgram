import Foundation
import Postbox
import TelegramCore
import AccountContext
import SwiftSignalKit

final class GGChatStreakManager {
    static let shared = GGChatStreakManager()

    private let lock = NSLock()
    private var cache: [Int64: Int] = [:]
    private var lastChecked: [Int64: TimeInterval] = [:]
    private var inFlight: Set<Int64> = []
    private let defaultsKey = "gg_chat_streaks_cache_v1"
    private let recheckInterval: TimeInterval = 300.0

    private init() {
        if let saved = UserDefaults.standard.dictionary(forKey: defaultsKey) as? [String: Int] {
            var loaded: [Int64: Int] = [:]
            for (k, v) in saved {
                if let id = Int64(k) {
                    loaded[id] = v
                }
            }
            self.cache = loaded
        }
    }

    func streak(for peerId: PeerId, context: AccountContext) -> Int {
        guard peerId.namespace == Namespaces.Peer.CloudUser, peerId != context.account.peerId else {
            return 0
        }

        let key = peerId.toInt64()
        let now = Date().timeIntervalSince1970

        self.lock.lock()
        let cached = self.cache[key] ?? 0
        let last = self.lastChecked[key] ?? 0
        let shouldRefresh = !self.inFlight.contains(key) && (now - last > self.recheckInterval)
        if shouldRefresh {
            self.inFlight.insert(key)
        }
        self.lock.unlock()

        if shouldRefresh {
            self.refreshStreak(for: peerId, context: context)
        }

        return cached
    }

    private func refreshStreak(for peerId: PeerId, context: AccountContext) {
        let key = peerId.toInt64()
        let _ = (context.account.postbox.transaction { transaction -> Int in
            if let user = transaction.getPeer(peerId) as? TelegramUser, user.botInfo != nil {
                return 0
            }

            let calendar = Calendar.current
            let today = calendar.startOfDay(for: Date())
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else {
                return 0
            }

            var streakCount = 0
            var lastDay: Date?

            transaction.scanTopMessages(peerId: peerId, namespace: Namespaces.Message.Cloud, limit: 1000) { message in
                let msgDay = calendar.startOfDay(for: Date(timeIntervalSince1970: TimeInterval(message.timestamp)))
                if let prevDay = lastDay {
                    if msgDay == prevDay {
                        return true
                    }
                    if let expectedPrev = calendar.date(byAdding: .day, value: -1, to: prevDay), msgDay == expectedPrev {
                        streakCount += 1
                        lastDay = msgDay
                        return true
                    }
                    return false
                } else {
                    if msgDay < yesterday {
                        return false
                    }
                    streakCount = 1
                    lastDay = msgDay
                    return true
                }
            }

            return streakCount
        }
        |> deliverOnMainQueue).start(next: { [weak self] days in
            guard let self = self else {
                return
            }
            let now = Date().timeIntervalSince1970
            var snapshotToSave: [String: Int]?

            self.lock.lock()
            let changed = (self.cache[key] != days)
            self.cache[key] = days
            self.lastChecked[key] = now
            self.inFlight.remove(key)
            if changed {
                var dict: [String: Int] = [:]
                for (k, v) in self.cache where v >= 2 {
                    dict[String(k)] = v
                }
                snapshotToSave = dict
            }
            self.lock.unlock()

            if let snapshot = snapshotToSave {
                UserDefaults.standard.set(snapshot, forKey: self.defaultsKey)
            }
        })
    }
}
