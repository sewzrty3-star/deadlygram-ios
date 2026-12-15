import Foundation
import Postbox
import SwiftSignalKit

/// DeadlyGram: a gift written as a word.
///
/// Typing a gift's name (say "роза") draws the real store gift card instead of plain
/// text. The card is the official Telegram one and nothing is sent to the server.
public final class DeadlyGramGiftStore {
    public static let shared = DeadlyGramGiftStore()

    /// A typed word and the piece of the gift title it stands for.
    private static let words: [String: String] = [
        "роза": "rose", "rose": "rose", "цветок": "flower", "flower": "flower", "букет": "bouquet",
        "кольцо": "ring", "ring": "ring",
        "мишка": "bear", "bear": "bear", "тедди": "teddy",
        "сердце": "heart", "heart": "heart", "любовь": "love", "love": "love",
        "шар": "balloon", "balloon": "balloon",
        "торт": "cake", "cake": "cake", "пирог": "pie", "pie": "pie",
        "звезда": "star", "star": "star",
        "луна": "moon", "moon": "moon",
        "корона": "crown", "crown": "crown",
        "алмаз": "diamond", "diamond": "diamond",
        "изумруд": "emerald", "emerald": "emerald",
        "сапфир": "sapphire", "sapphire": "sapphire",
        "рубин": "ruby", "ruby": "ruby",
        "жемчуг": "pearl", "pearl": "pearl",
        "шоколад": "chocolate", "chocolate": "chocolate",
        "кофе": "coffee", "coffee": "coffee",
        "шампанское": "champagne", "champagne": "champagne",
        "пиво": "beer", "beer": "beer",
        "вино": "wine", "wine": "wine",
        "пицца": "pizza", "pizza": "pizza",
        "бургер": "burger", "burger": "burger",
        "мороженое": "ice cream", "icecream": "ice cream",
        "клубника": "strawberry", "strawberry": "strawberry",
        "персик": "peach", "peach": "peach",
        "авокадо": "avocado", "avocado": "avocado",
        "кактус": "cactus", "cactus": "cactus",
        "бабочка": "butterfly", "butterfly": "butterfly",
        "сова": "owl", "owl": "owl",
        "кошка": "cat", "cat": "cat",
        "собака": "dog", "dog": "dog",
        "лиса": "fox", "fox": "fox",
        "волк": "wolf", "wolf": "wolf",
        "лев": "lion", "lion": "lion",
        "тигр": "tiger", "tiger": "tiger",
        "слон": "elephant", "elephant": "elephant",
        "динозавр": "dino", "dino": "dino",
        "дракон": "dragon", "dragon": "dragon",
        "единорог": "unicorn", "unicorn": "unicorn",
        "пегас": "pegasus", "pegasus": "pegasus",
        "черепаха": "turtle", "turtle": "turtle",
        "пингвин": "penguin", "penguin": "penguin",
        "фламинго": "flamingo", "flamingo": "flamingo",
        "павлин": "peacock", "peacock": "peacock",
        "улитка": "snail", "snail": "snail",
        "осьминог": "octopus", "octopus": "octopus",
        "кит": "whale", "whale": "whale",
        "дельфин": "dolphin", "dolphin": "dolphin",
        "акула": "shark", "shark": "shark",
        "рыба": "fish", "fish": "fish",
        "лягушка": "frog", "frog": "frog",
        "змея": "snake", "snake": "snake",
        "паук": "spider", "spider": "spider",
        "сокол": "falcon", "falcon": "falcon",
        "орёл": "eagle", "eagle": "eagle",
        "ракета": "rocket", "rocket": "rocket",
        "самолёт": "plane", "plane": "plane",
        "машина": "car", "car": "car",
        "лодка": "boat", "boat": "boat",
        "фейерверк": "firework", "firework": "firework", "салют": "fireworks",
        "свеча": "candle", "candle": "candle",
        "колокольчик": "bell", "bell": "bell",
        "зонт": "umbrella", "umbrella": "umbrella",
        "книга": "book", "book": "book",
        "карандаш": "pencil", "pencil": "pencil",
        "гитара": "guitar", "guitar": "guitar",
        "барабан": "drum", "drum": "drum",
        "микрофон": "microphone", "microphone": "microphone",
        "наушники": "headphone", "headphone": "headphone",
        "камера": "camera", "camera": "camera",
        "телефон": "phone", "phone": "phone",
        "часы": "watch", "watch": "watch",
        "очки": "glasses", "glasses": "glasses",
        "шляпа": "hat", "hat": "hat",
        "платье": "dress", "dress": "dress",
        "рубашка": "shirt", "shirt": "shirt",
        "носки": "sock", "sock": "sock",
        "сумка": "bag", "bag": "bag",
        "ключ": "key", "key": "key",
        "замок": "lock", "lock": "lock",
        "сундук": "chest", "chest": "chest",
        "монета": "coin", "coin": "coin",
        "деньги": "money", "money": "money",
        "доллар": "dollar", "dollar": "dollar",
        "подарок": "gift", "gift": "gift",
        "снег": "snow", "snow": "snow",
        "огонь": "fire", "fire": "fire",
        "радуга": "rainbow", "rainbow": "rainbow",
        "солнце": "sun", "sun": "sun",
        "глобус": "globe", "globe": "globe",
        "планета": "planet", "planet": "planet",
        "комета": "comet", "comet": "comet",
        "музыка": "music", "music": "music",
    ]

    private var gifts: [StarGift] = []
    private var loading = false

    private init() {
    }

    /// Reads the store catalog once. Safe to call from anywhere and as often as needed.
    public func ensureLoaded(account: Account) {
        if self.loading || !self.gifts.isEmpty {
            return
        }
        self.loading = true
        let _ = (TelegramEngine(account: account).payments.cachedStarGifts()
        |> take(1)
        |> deliverOnMainQueue).start(next: { [weak self] list in
            guard let self else {
                return
            }
            if let list, !list.isEmpty {
                self.gifts = list
            }
            self.loading = false
        })
    }

    /// The store gift a typed word stands for, if any.
    public func gift(forText text: String) -> StarGift? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty, normalized.count <= 32 else {
            return nil
        }
        guard let keyword = DeadlyGramGiftStore.words[normalized] else {
            return nil
        }
        for gift in self.gifts {
            if case let .generic(value) = gift, let title = value.title, title.lowercased().contains(keyword) {
                return gift
            }
        }
        return nil
    }
}

public enum DeadlyGramLocalGift {
    /// The gift action a plain text message should be drawn with, if the text names a gift.
    public static func localAction(for message: Message) -> TelegramMediaAction? {
        guard message.media.isEmpty else {
            return nil
        }
        guard let gift = DeadlyGramGiftStore.shared.gift(forText: message.text) else {
            return nil
        }
        return TelegramMediaAction(action: .starGift(
            gift: gift,
            convertStars: nil,
            text: nil,
            entities: nil,
            nameHidden: false,
            savedToProfile: false,
            converted: false,
            upgraded: false,
            canUpgrade: false,
            upgradeStars: nil,
            isRefunded: false,
            isPrepaidUpgrade: false,
            upgradeMessageId: nil,
            peerId: nil,
            senderId: nil,
            savedId: nil,
            prepaidUpgradeHash: nil,
            giftMessageId: nil,
            upgradeSeparate: false,
            isAuctionAcquired: false,
            toPeerId: nil,
            number: nil
        ))
    }
}
