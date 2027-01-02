import Foundation

enum DateHelpers {
    static var calendar: Calendar { Calendar.current }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }

    /// Blocks keyed by the start of the day they belong to, keeping their order.
    /// A calendar looks up every day it draws, so scan the blocks once instead
    /// of once per cell.
    static func blocksByDay(_ blocks: [YohakuBlock]) -> [Date: [YohakuBlock]] {
        Dictionary(grouping: blocks) { calendar.startOfDay(for: $0.date) }
    }

    /// Where a screen showing `displayed` should be after time has passed. A
    /// screen left on the current period follows it to the new one; a period
    /// the person navigated to stays put.
    static func followingCurrent(
        _ component: Calendar.Component,
        displayed: Date,
        lastSeen: Date,
        now: Date
    ) -> Date {
        guard !calendar.isDate(lastSeen, equalTo: now, toGranularity: component),
              calendar.isDate(displayed, equalTo: lastSeen, toGranularity: component) else {
            return displayed
        }
        return now
    }

    /// The seven days of the week containing `date`, ordered by the user's locale.
    static func daysOfWeek(containing date: Date) -> [Date] {
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: date) else {
            return []
        }
        return (0..<7).compactMap {
            calendar.date(byAdding: .day, value: $0, to: interval.start)
        }
    }

    /// All days of the month containing `date`.
    static func daysOfMonth(containing date: Date) -> [Date] {
        guard let interval = calendar.dateInterval(of: .month, for: date),
              let dayCount = calendar.range(of: .day, in: .month, for: date)?.count else {
            return []
        }
        return (0..<dayCount).compactMap {
            calendar.date(byAdding: .day, value: $0, to: interval.start)
        }
    }

    /// Leading offset (0-6) of the month's first day within a locale-ordered week row.
    static func leadingEmptyCount(forMonthContaining date: Date) -> Int {
        guard let interval = calendar.dateInterval(of: .month, for: date) else { return 0 }
        let weekday = calendar.component(.weekday, from: interval.start)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    /// One-letter weekday names in the order the month grid lays its columns out.
    static func weekdaySymbols(in calendar: Calendar = calendar) -> [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let offset = calendar.firstWeekday - 1
        return Array(symbols[offset...] + symbols[..<offset])
    }
}
