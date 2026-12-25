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
        for s in Skin.allCases { XCTAssertGreaterThan(Art.playerFist(s).size().width, 0) }
    }
}
