import SwiftUI
import XCTest
@testable import Yohaku

final class CalendarBehaviorTests: XCTestCase {
    private let calendar = Calendar.current

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private func block(_ title: String, on day: Date) -> YohakuBlock {
        YohakuBlock(title: title, date: day, startTime: day, endTime: day.addingTimeInterval(1800))
    }

    func testAScreenLeftOnTodayFollowsToTheNextDay() {
        let now = date(2027, 1, 2, 7)
        XCTAssertEqual(
            DateHelpers.followingCurrent(.day, displayed: date(2027, 1, 1, 9), lastSeen: date(2027, 1, 1, 22), now: now),
            now
        )
    }

    func testADayTheUserNavigatedToStaysPut() {
        let chosen = date(2027, 1, 9)
        XCTAssertEqual(
            DateHelpers.followingCurrent(.day, displayed: chosen, lastSeen: date(2027, 1, 1), now: date(2027, 1, 2)),
            chosen
        )
    }

    func testNothingMovesWithinTheSamePeriod() {
        let displayed = date(2027, 1, 1)
        XCTAssertEqual(
            DateHelpers.followingCurrent(.month, displayed: displayed, lastSeen: displayed, now: date(2027, 1, 31)),
            displayed
        )
    }

    func testBlocksAreFoundUnderEveryDayTheCalendarDraws() {
        let days = DateHelpers.daysOfMonth(containing: date(2027, 1, 15))
        let blocks = days.map { block("Space", on: $0) } + [block("Second", on: days[3])]
        let byDay = DateHelpers.blocksByDay(blocks)

        XCTAssertEqual(days.compactMap { byDay[$0]?.count }.reduce(0, +), 32)
        XCTAssertEqual(byDay[days[3]]?.map(\.title), ["Space", "Second"])
    }

    func testSwipeDirectionIsMirroredInRightToLeftLanguages() {
        let left = CGSize(width: -80, height: 5)
        XCTAssertEqual(PeriodSwipe.shift(for: left, layoutDirection: .leftToRight), 1)
        XCTAssertEqual(PeriodSwipe.shift(for: left, layoutDirection: .rightToLeft), -1)
        let right = CGSize(width: 80, height: 5)
        XCTAssertEqual(PeriodSwipe.shift(for: right, layoutDirection: .leftToRight), -1)
        XCTAssertEqual(PeriodSwipe.shift(for: right, layoutDirection: .rightToLeft), 1)
    }

    func testVerticalAndShortDragsDoNotTurnThePage() {
        XCTAssertNil(PeriodSwipe.shift(for: CGSize(width: -50, height: 90), layoutDirection: .leftToRight))
        XCTAssertNil(PeriodSwipe.shift(for: CGSize(width: -35, height: 0), layoutDirection: .leftToRight))
    }

    func testWeekdayHeaderStartsOnTheSameDayAsTheGrid() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ja_JP")

        calendar.firstWeekday = 1
        XCTAssertEqual(DateHelpers.weekdaySymbols(in: calendar), ["日", "月", "火", "水", "木", "金", "土"])

        calendar.firstWeekday = 2
        XCTAssertEqual(DateHelpers.weekdaySymbols(in: calendar), ["月", "火", "水", "木", "金", "土", "日"])

        calendar.firstWeekday = 7
        XCTAssertEqual(DateHelpers.weekdaySymbols(in: calendar), ["土", "日", "月", "火", "水", "木", "金"])
    }
}
