import Foundation
import Postbox

/// DeadlyGram: local-only profile decorations.
///
/// Nothing in here is sent to the server: a decoration only changes how a peer
/// is drawn on this device, and it is dropped as soon as the app is removed.
public final class DeadlyGramDecorations {
    public struct Decoration: Codable {
        public var name: String
        public var phone: String?
        public var sourcePeerId: Int64

        public init(name: String, phone: String?, sourcePeerId: Int64) {
            self.name = name
            self.phone = phone
            self.sourcePeerId = sourcePeerId
        }
    }

    public static let shared = DeadlyGramDecorations()

    private let storageKey = "DeadlyGramProfileDecorations"
    private var storage: [Int64: Decoration] = [:]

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

    private func save() {
        if let data = try? JSONEncoder().encode(self.storage) {
            UserDefaults.standard.set(data, forKey: self.storageKey)
        }
    }
}
