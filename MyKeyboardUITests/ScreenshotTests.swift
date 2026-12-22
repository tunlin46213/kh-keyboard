import XCTest

final class ScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Launches the app and types a real Khmer word — "ខ្មែរ" (Khmer) — key by
    /// key through the actual preview UI, then screenshots the result. This
    /// exercises the two things that matter for correct Khmer rendering:
    ///   1. a subscript (coeng) consonant: ខ + ្ (U+17D2 COENG) + ម
    ///   2. a pre-base vowel that visually reorders in front of its
    ///      consonant: ម + ែ, which the system font must draw as "ម" with
    ///      "ែ" to its left
    /// Unlike the first four buttons on a layer (which can be an invalid,
    /// vowel-on-vowel sequence and legitimately render as dotted circles),
    /// this is a real word, so a correct screenshot is actual proof the
    /// font's Khmer shaping is working — no reordering code needed in the
    /// app itself, since Unicode Khmer already stores consonant-then-vowel
    /// in logical order and CoreText/HarfBuzz handle the visual reorder.
    func testCaptureKeyboardPreview() throws {
        let app = XCUIApplication()
        app.launch()

        let keyboard = app.otherElements["KeyboardPreview"]
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10), "Keyboard preview did not appear")

        func tapKey(_ label: String, file: StaticString = #filePath, line: UInt = #line) {
            let key = app.buttons[label]
            XCTAssertTrue(key.waitForExistence(timeout: 5), "Key '\(label)' not found", file: file, line: line)
            key.tap()
        }

        // ខ ្ ម — base layer: consonant, coeng, consonant (subscript ម under ខ)
        tapKey("ខ")
        tapKey("្")
        tapKey("ម")

        // Shift is an icon key now (no text label), found by its stable
        // identifier rather than its visible glyph — tapping it toggles the
        // layer regardless of which of its two icons is currently showing.
        tapKey("key-shift") // → shift layer, for ែ (pre-base vowel)
        tapKey("ែ")
        tapKey("key-shift") // → back to base layer, for the final consonant

        tapKey("រ")

        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "KeyboardPreview"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
