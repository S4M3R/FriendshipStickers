import XCTest

/// QA walkthrough of the Book tab, sticker detail, share bar and profile.
/// Takes a screenshot at every step (kept as XCTAttachments, export with xcresulttool).
final class BookQAUITests: XCTestCase {
    private var app: XCUIApplication!
    private var step = 0

    override func setUp() {
        continueAfterFailure = true
        app = XCUIApplication()
        app.launchArguments += ProcessInfo.processInfo.environment["QA_EXTRA_ARGS"]?
            .split(separator: " ").map(String.init) ?? []
        app.launch()
    }

    private func snap(_ name: String) {
        step += 1
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = String(format: "%02d-%@", step, name)
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func pause(_ s: Double = 0.8) { Thread.sleep(forTimeInterval: s) }

    private var collections: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'book.collection.'"))
    }

    func testBookWalkthrough() {
        XCTAssertTrue(app.buttons["book.profile"].waitForExistence(timeout: 15))
        pause(1.5)
        snap("book-root")
        app.swipeUp(); pause()
        snap("book-root-scrolled")
        app.swipeUp(); pause()
        snap("book-root-bottom")
        app.swipeDown(); app.swipeDown(); app.swipeDown(); pause()

        let count = collections.count
        XCTAssertGreaterThan(count, 0, "no collections")
        // First collection deep dive.
        collections.element(boundBy: 0).tap(); pause(1.2)
        snap("collection-0")
        for f in ["friends", "places", "things", "all"] {
            let chip = app.buttons["collection.filter.\(f)"]
            if chip.exists { chip.tap(); pause(0.6); snap("collection-0-filter-\(f)") }
        }

        let have = app.buttons.matching(identifier: "collection.have")
        if have.count > 0 {
            have.element(boundBy: 0).tap(); pause(1.5)
            snap("detail-front")
            let flip = app.buttons["detail.flip"]
            if flip.exists { flip.tap(); pause(1.2); snap("detail-back"); flip.tap(); pause(1.0) }
            let card = app.otherElements.firstMatch
            card.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.4))
                .press(forDuration: 0.05, thenDragTo: card.coordinate(withNormalizedOffset: CGVector(dx: 0.6, dy: 0.42)))
            pause(1.0); snap("detail-after-drag")
            let copy = app.buttons["Copy"]
            if copy.exists { copy.tap(); pause(0.4); snap("detail-copy-toast") }
            let send = app.buttons["Send"]
            if send.exists {
                send.tap(); pause(2.0); snap("detail-share-sheet")
                // dismiss share sheet
                let close = app.buttons["Close"].firstMatch
                if app.navigationBars.buttons["Close"].exists { app.navigationBars.buttons["Close"].tap() }
                else { app.swipeDown(velocity: .fast) }
                pause(1.0)
                _ = close
            }
            let wa = app.buttons["WhatsApp"]
            if wa.exists { wa.tap(); pause(2.0); snap("detail-whatsapp") ; if app.alerts.count > 0 { app.alerts.buttons.firstMatch.tap(); pause(0.5) } }
            if app.buttons["detail.close"].exists { app.buttons["detail.close"].tap() }
            pause(1.0)
            snap("detail-dismissed")
        }

        let missing = app.buttons.matching(identifier: "collection.missing")
        if missing.count > 0 {
            let m = missing.element(boundBy: 0)
            var tries = 0
            while !m.isHittable && tries < 4 { app.swipeUp(); tries += 1 }
            m.tap(); pause(0.5)
            snap("collection-missing-hint")
        }
        let getPack = app.buttons["collection.getPack"]
        var tries = 0
        while getPack.exists && !getPack.isHittable && tries < 5 { app.swipeUp(); tries += 1 }
        pause(0.5)
        snap("collection-bottom")
        if getPack.exists && getPack.isHittable {
            getPack.tap(); pause(1.5)
            snap("get-pack-sheet")
            app.swipeDown(velocity: .fast); pause(1.0)
            snap("get-pack-dismissed")
        }
        app.navigationBars.buttons.firstMatch.tap(); pause(1.0)
        snap("back-to-root")

        // Every other collection: top + bottom.
        for i in 1..<count {
            let c = collections.element(boundBy: i)
            var t = 0
            while !c.isHittable && t < 6 { app.swipeUp(); t += 1 }
            guard c.isHittable else { continue }
            c.tap(); pause(1.2)
            snap("collection-\(i)")
            app.swipeUp(); app.swipeUp(); pause(0.6)
            snap("collection-\(i)-bottom")
            app.navigationBars.buttons.firstMatch.tap(); pause(1.0)
        }
    }

    func testProfile() {
        XCTAssertTrue(app.buttons["book.profile"].waitForExistence(timeout: 15))
        app.buttons["book.profile"].tap(); pause(1.5)
        snap("profile")
        app.swipeUp(); pause()
        snap("profile-scrolled")
        app.swipeDown(); pause()
        if app.buttons["profile.stickerize"].exists {
            app.buttons["profile.stickerize"].tap(); pause(1.0)
            snap("profile-stickerizing")
            pause(8)
            snap("profile-stickerized")
        }
        let photos = app.buttons["Photos"]
        if photos.exists {
            photos.tap(); pause(3)
            snap("profile-photo-picker")
            // The picker is out-of-process: tap the first photo by coordinate.
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.38)).tap(); pause(3)
            snap("profile-after-photo")
            app.swipeUp(); pause()
            snap("profile-after-photo-scrolled")
            if app.buttons["profile.stickerize"].exists {
                app.buttons["profile.stickerize"].tap(); pause(1.0)
                snap("profile-stickerizing-2")
                pause(10)
                snap("profile-stickerized-2")
            }
        }
        let field = app.textFields.firstMatch
        if field.exists && field.isHittable { field.tap(); pause(0.6); snap("profile-keyboard") }
        app.buttons["Cancel"].firstMatch.tap(); pause(1.0)
        snap("profile-cancelled")
    }
}
