import UIKit
import XCTest
@testable import FistBumpMania

final class WalletTests: StoreTestCase {
    func testReward() {
        XCTAssertEqual(Wallet.reward(score: 0), 0)
        XCTAssertEqual(Wallet.reward(score: 25), 1)
        XCTAssertEqual(Wallet.reward(score: 1250), 12)
    }

    func testBuyNeedsEnoughCoins() {
        var w = Wallet()
        w.earn(Skin.golden.price - 1)
        let before = w
        XCTAssertFalse(w.buy(.golden))
        XCTAssertEqual(w, before)
        w.earn(1)
        XCTAssertTrue(w.buy(.golden))
        XCTAssertEqual(w.coins, 0)
        XCTAssertEqual(w.selected, .golden)
    }

    func testCannotBuyTwiceOrWearUnowned() {
        var w = Wallet()
        w.earn(1000)
        XCTAssertTrue(w.buy(.ice))
        let coins = w.coins
        XCTAssertFalse(w.buy(.ice))
        XCTAssertEqual(w.coins, coins)
        XCTAssertFalse(w.select(.robot))
        XCTAssertEqual(w.selected, .ice)
    }

    func testSavedAndLoaded() {
        XCTAssertEqual(Store.wallet, Wallet())
        var w = Wallet()
        w.earn(200)
        XCTAssertTrue(w.buy(.robot))
        Store.wallet = w
        XCTAssertEqual(Store.wallet, w)
    }

    func testEverySkinHasArt() {
        var names: [String] = GameMode.allCases.map { $0.icon }
        names += Skin.allCases.compactMap { $0.trail }
        names += Powerup.allCases.map { $0.icon }
        let orbs: [OrbKind] = [.heart, .star, .bomb]
        names += orbs.map { $0.icon }
        names += ["boom", "glow", "coin", "gear", "palette", "lock", "heart_empty", "flame", "snowflake", "launch", "fist_frozen", "foe_spike", "foe_icy"]
        for s in Skin.allCases { names += Art.Mood.allCases.map { "fist_\(s.rawValue)_\($0.rawValue)" } }
        for f in Art.foes + Campaign.bosses.map({ $0.profile.art }) { names += Art.FoeMood.allCases.map { "foe_\(f)_\($0.rawValue)" } }
        for n in names { XCTAssertNotNil(UIImage(named: n), "missing image: \(n)") }
        XCTAssertNotNil(UIFont(name: gameFont, size: 20), "missing font")
    }
}
