import XCTest

final class ScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Launches the app, taps a few keys on the embedded preview so the
    /// screenshot shows typed text and not just an empty field, then
    /// attaches a full-screen screenshot to the test result for CI to export.
    func testCaptureKeyboardPreview() throws {
        let app = XCUIApplication()
        app.launch()

        let keyboard = app.otherElements["KeyboardPreview"]
        XCTAssertTrue(keyboard.waitForExistence(timeout: 10), "Keyboard preview did not appear")

        // Tap a handful of keys so the preview isn't blank.
        let keys = keyboard.buttons.allElementsBoundByIndex
        for key in keys.prefix(4) where key.isHittable {
            key.tap()
        }

        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "KeyboardPreview"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
