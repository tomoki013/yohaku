import XCTest

final class YohakuExperienceUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testReflectionCardCanBeDismissedWithoutAnswer() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ScreenshotMode",
            "-ReflectionPreview",
            "-AppleLanguages", "(ja)",
            "-AppleLocale", "ja_JP",
        ]
        app.launch()

        let question = app.staticTexts["reflection-question"].firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10))

        app.buttons["閉じる"].firstMatch.tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
    }

    /// The card sits inside a screen that is itself swiped to change day. Waving
    /// the card away must not also turn the page.
    func testSwipingTheReflectionCardAwayStaysOnToday() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-ScreenshotMode",
            "-ReflectionPreview",
            "-AppleLanguages", "(ja)",
            "-AppleLocale", "ja_JP",
        ]
        app.launch()

        let question = app.staticTexts["reflection-question"].firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        let today = app.staticTexts[Date().formatted(
            .dateTime.year().month().day().weekday(.wide).locale(Locale(identifier: "ja_JP"))
        )]
        XCTAssertTrue(today.exists)

        let start = question.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: -160, dy: 0)))

        XCTAssertTrue(question.waitForNonExistence(timeout: 5))
        XCTAssertTrue(today.exists, "swiping the card also changed the day")
    }
}
