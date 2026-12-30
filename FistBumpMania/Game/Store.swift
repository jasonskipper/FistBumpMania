import Foundation

/// Local persistence (UserDefaults): best scores and settings.
enum Store {
    /// Replaced in tests so they never touch real saves.
    static var d = UserDefaults.standard

    /// yyyymmdd for the Daily Challenge seed and best-score key.
    static func dailyKey(date: Date = Date()) -> Int {
        // Always Gregorian: some phones use other calendars, with different year numbers.
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 0) * 10000 + (c.month ?? 0) * 100 + (c.day ?? 0)
    }

    private static func key(_ mode: GameMode) -> String {
        mode == .daily ? "best_daily_\(dailyKey())" : "best_\(mode.rawValue)"
    }

    static func best(_ mode: GameMode) -> Int {
        let v = d.integer(forKey: key(mode))
        // v1 stored the endless best under "bestScore".
        return mode == .endless ? max(v, d.integer(forKey: "bestScore")) : v
    }

    /// Saves if higher. Returns true when it is a new best.
    @discardableResult
    static func submit(score: Int, mode: GameMode) -> Bool {
        guard score > best(mode) else { return false }
        d.set(score, forKey: key(mode))
        return true
    }

    /// Highest boss (0-based) reached so far.
    static var bossReached: Int {
        get { d.integer(forKey: "bossReached") }
        set { d.set(newValue, forKey: "bossReached") }
    }

    /// Hazards whose first-time tip has been shown.
    static var seenTips: Set<String> {
        get { Set(d.stringArray(forKey: "seenTips") ?? []) }
        set { d.set(newValue.sorted(), forKey: "seenTips") }
    }

    static var wallet: Wallet {
        get { d.data(forKey: "wallet").flatMap { try? JSONDecoder().decode(Wallet.self, from: $0) } ?? Wallet() }
        set { d.set(try? JSONEncoder().encode(newValue), forKey: "wallet") }
    }

    static var soundOn: Bool {
        get { d.object(forKey: "sound") as? Bool ?? true }
        set { d.set(newValue, forKey: "sound") }
    }

    static var musicOn: Bool {
        get { d.object(forKey: "music") as? Bool ?? true }
        set { d.set(newValue, forKey: "music") }
    }

    /// The tutorial was finished or skipped.
    static var tutorialDone: Bool {
        get { d.bool(forKey: "tutorialDone") }
        set { d.set(newValue, forKey: "tutorialDone") }
    }

    /// No shaking, flashing or slow motion.
    static var reduceEffects: Bool {
        get { d.bool(forKey: "reduceEffects") }
        set { d.set(newValue, forKey: "reduceEffects") }
    }

    static var hapticsOn: Bool {
        get { d.object(forKey: "haptics") as? Bool ?? true }
        set { d.set(newValue, forKey: "haptics") }
    }
}
