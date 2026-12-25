import Foundation

/// Local persistence (UserDefaults): best scores and settings.
enum Store {
    private static let d = UserDefaults.standard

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

    static var hapticsOn: Bool {
        get { d.object(forKey: "haptics") as? Bool ?? true }
        set { d.set(newValue, forKey: "haptics") }
    }
}
