import Foundation
import Postbox
import SwiftSignalKit

/// DeadlyGram: local-only profile decorations.
///
/// Nothing in here is sent to the server: a decoration only changes how a peer
/// is drawn on this device, and it is dropped as soon as the app is removed.
public final class DeadlyGramDecorations {
    public struct Decoration: Codable {
        public var name: String
        public var phone: String?
        public var sourcePeerId: Int64
        public var isVerified: Bool
        public var verificationIconFileId: Int64?

        public init(name: String, phone: String?, sourcePeerId: Int64, isVerified: Bool, verificationIconFileId: Int64?) {
            self.name = name
            self.phone = phone
            self.sourcePeerId = sourcePeerId
            self.isVerified = isVerified
            self.verificationIconFileId = verificationIconFileId
        }
    }

    public static let shared = DeadlyGramDecorations()

    private let storageKey = "DeadlyGramProfileDecorations"
    private var storage: [Int64: Decoration] = [:]

    /// The peers a decoration copies from. Kept in memory only: the name survives a
    /// relaunch on its own, the avatar is restored once the source peer is seen again.
    private var sourcePeers: [Int64: Peer] = [:]
    private var pendingLoads: Set<Int64> = []

    private init() {
        if let data = UserDefaults.standard.data(forKey: self.storageKey),
           let decoded = try? JSONDecoder().decode([Int64: Decoration].self, from: data) {
            self.storage = decoded
        }
    }

    public func decoration(for peerId: PeerId) -> Decoration? {
        return self.storage[peerId.toInt64()]
    }

    public func setDecoration(_ decoration: Decoration?, for peerId: PeerId) {
        if let decoration {
            self.storage[peerId.toInt64()] = decoration
        } else {
            self.storage.removeValue(forKey: peerId.toInt64())
        }
        self.save()
    }

    public func cacheSourcePeer(_ peer: Peer, forId id: Int64) {
        self.sourcePeers[id] = peer
    }

    /// Reads a peer from the local database. UI code calls this instead of touching
    /// Postbox directly.
    public func loadPeer(account: Account, peerId: PeerId) -> Signal<Peer, NoError> {
        return account.postbox.loadedPeerWithId(peerId)
    }

    public func sourcePeer(for decoration: Decoration) -> Peer? {
        return self.sourcePeers[decoration.sourcePeerId]
    }

    /// Brings back the avatars of decorated peers after a relaunch. Called whenever an
    /// avatar is drawn, so the first screen may show the original picture and the
    /// decorated one once the source peer is read back from the database.
    public func prefetchSourcePeers(account: Account) {
        for decoration in self.storage.values {
            let id = decoration.sourcePeerId
            if self.sourcePeers[id] != nil || self.pendingLoads.contains(id) {
                continue
            }
            self.pendingLoads.insert(id)
            let _ = (account.postbox.loadedPeerWithId(PeerId(id))
            |> deliverOnMainQueue
            |> start(next: { [weak self] peer in
                self?.sourcePeers[id] = peer
                self?.pendingLoads.remove(id)
            }))
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(self.storage) {
            UserDefaults.standard.set(data, forKey: self.storageKey)
        }
    }
}
