import XCTest
@testable import Yohaku

final class LocalizationTests: XCTestCase {
    private func bundle(_ language: String) throws -> Bundle {
        let path = try XCTUnwrap(Bundle.main.path(forResource: language, ofType: "lproj"), language)
        return try XCTUnwrap(Bundle(path: path))
    }

    /// Without an entry the system prompt falls back to English.
    func testEveryShippedLanguageExplainsTheTrackingPrompt() throws {
        XCTAssertEqual(Bundle.main.localizations.filter { $0 != "Base" }.count, 18)
        for language in Bundle.main.localizations where language != "Base" {
            let text = try bundle(language).localizedString(
                forKey: "NSUserTrackingUsageDescription", value: nil, table: "InfoPlist"
            )
            XCTAssertNotEqual(text, "NSUserTrackingUsageDescription", language)
        }
    }

    func testMonthSummaryAgreesWithTheCount() throws {
        let format = try bundle("en").localizedString(forKey: "month.summary.count", value: nil, table: nil)
        let locale = Locale(identifier: "en_US")
        XCTAssertEqual(String(format: format, locale: locale, 1), "1 quiet moment this month.")
        XCTAssertEqual(String(format: format, locale: locale, 3), "3 quiet moments this month.")
    }
}
