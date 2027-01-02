import SwiftUI
import SwiftData

struct MonthView: View {
    @Query(sort: \YohakuBlock.startTime) private var blocks: [YohakuBlock]
    @Binding var displayedMonth: Date
    var isSelected = true
    var onSelectDay: (Date) -> Void = { _ in }

    @State private var isShowingSettings = false
    @State private var slideDirection = 1

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 7)

    private var days: [Date] {
        DateHelpers.daysOfMonth(containing: displayedMonth)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("tab.month")
                        .font(.system(size: 36, weight: .semibold, design: .serif))

                    monthSelector

                    weekdayHeader

                    monthGrid
                        .id(DateHelpers.calendar.dateInterval(of: .month, for: displayedMonth)?.start)
                        .transition(.period(direction: slideDirection))

                    Divider()
                        .overlay(Color.primary.opacity(0.1))
                        .padding(.top, 8)

                    monthSummary
                }
                .padding(24)
                .padding(.bottom, 32)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onPeriodSwipe(perform: shiftMonth)
            .background(Color(.systemBackground))
            .yohakuBanner(
                isScreenEligible: isSelected,
                isModalPresented: isShowingSettings
            )
            .toolbar {
                BrandToolbarItem()
                SettingsToolbarItem(isShowingSettings: $isShowingSettings)
            }
            .sheet(isPresented: $isShowingSettings) {
                SettingsView()
            }
        }
    }

    private var monthSelector: some View {
        PeriodSelector(
            previousLabel: "accessibility.previous_month",
            nextLabel: "accessibility.next_month",
            onShift: shiftMonth
        ) {
            Text(displayedMonth, format: .dateTime.year().month(.wide))
                .font(.subheadline)
        }
    }

    /// Stays put while the months slide under it. Hidden from VoiceOver because
    /// every day already reads out its full date.
    private var weekdayHeader: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(DateHelpers.weekdaySymbols().enumerated()), id: \.offset) { _, symbol in
                Text(verbatim: symbol)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .padding(.bottom, -12)
        .accessibilityHidden(true)
    }

    private var monthGrid: some View {
        let blocksByDay = DateHelpers.blocksByDay(blocks)

        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(0..<DateHelpers.leadingEmptyCount(forMonthContaining: displayedMonth), id: \.self) { _ in
                Color.clear
                    .aspectRatio(1, contentMode: .fit)
                    .accessibilityHidden(true)
            }

            ForEach(days, id: \.self) { day in
                dayCell(day, hasBlocks: blocksByDay[day] != nil)
            }
        }
        .animation(.easeInOut(duration: 0.24), value: displayedMonth)
    }

    private func dayCell(_ day: Date, hasBlocks: Bool) -> some View {
        let isToday = DateHelpers.isSameDay(day, Date())

        return Button {
            onSelectDay(day)
        } label: {
            RoundedRectangle(cornerRadius: 2)
                .fill(hasBlocks ? Color.primary : Color.primary.opacity(0.055))
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                if isToday {
                    // On a filled cell a ring in the same colour disappears,
                    // so it is cut out of the fill instead.
                    RoundedRectangle(cornerRadius: 2)
                        .stroke(
                            hasBlocks ? Color(.systemBackground) : Color.primary.opacity(0.55),
                            lineWidth: 1.5
                        )
                        .padding(hasBlocks ? 4 : 0)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            Text(verbatim: String(
                format: NSLocalizedString(
                    hasBlocks ? "accessibility.day_has_yohaku %@" : "accessibility.day_no_yohaku %@",
                    comment: ""
                ),
                day.formatted(date: .long, time: .omitted)
            ))
        )
    }

    private var monthSummary: some View {
        let count = blocks.count {
            DateHelpers.calendar.isDate($0.date, equalTo: displayedMonth, toGranularity: .month)
        }

        return VStack(alignment: .leading, spacing: 10) {
            Text("month.summary.title")
                .font(.title3)
                .fontWeight(.medium)
            Text(verbatim: String.localizedStringWithFormat(
                NSLocalizedString(
                    count == 0 ? "month.summary.empty" : "month.summary.count",
                    comment: ""
                ),
                count
            ))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func shiftMonth(_ value: Int) {
        guard let shifted = DateHelpers.calendar.date(byAdding: .month, value: value, to: displayedMonth) else {
            return
        }
        slideDirection = value
        withAnimation(.easeInOut(duration: 0.24)) {
            displayedMonth = shifted
        }
    }
}

#Preview {
    MonthView(displayedMonth: .constant(Date()))
        .modelContainer(for: YohakuBlock.self, inMemory: true)
}
