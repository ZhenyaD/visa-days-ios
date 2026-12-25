import SwiftUI
import VisaDaysCore

struct CalendarMonth: Equatable {
    let year: Int
    let month: Int

    init(_ day: Day) {
        year = day.components.year
        month = day.components.month
    }

    private var first: Day { Day(year: year, month: month, day: 1) }
    var next: CalendarMonth { CalendarMonth(first + 31) }
    var previous: CalendarMonth { CalendarMonth(first - 1) }
    var title: String { "\(Day.monthNames[month - 1]) \(year)" }

    /// Every day of the month, with empty places so that the week starts on Monday.
    var cells: [Day?] {
        let next = next.first
        return Array(repeating: nil, count: first.weekday) + (0..<(next - first)).map { first + $0 }
    }
}

/// One month. Shows the chosen range, days over the limit in red, and a dot on days of other trips.
struct MonthCalendar: View {
    @Binding var month: CalendarMonth
    let form: TripForm
    let check: TripCheck?
    let ledger: Ledger
    let select: (Day) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                arrow("chevron.left", "Previous month", month.previous).padding(.leading, -12)
                Spacer()
                Text(month.title).fontWeight(.medium)
                Spacer()
                arrow("chevron.right", "Next month", month.next).padding(.trailing, -12)
            }
            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"], id: \.self) { name in
                    Text(name).font(.footnote).foregroundStyle(Theme.mute).frame(height: 24)
                }
                .accessibilityHidden(true)
                ForEach(Array(month.cells.enumerated()), id: \.offset) { _, day in
                    if let day { cell(day) } else { Color.clear.frame(height: 44) }
                }
            }
        }
    }

    private func arrow(_ symbol: String, _ label: String, _ target: CalendarMonth) -> some View {
        Button { month = target } label: {
            Image(systemName: symbol).font(.body.weight(.medium)).frame(width: 44, height: 44)
        }
        .accessibilityLabel(label)
    }

    private func cell(_ day: Day) -> some View {
        let isPast = form.kind == .past
        let isDisabled = isPast ? day > ledger.today : day < ledger.today
        let isStart = day == form.from
        let isEnd = day == form.to
        let isEdge = isStart || isEnd
        let isInRange = form.from.map { from in form.to.map { from...$0 ~= day } ?? false } ?? false
        let isLong = form.from != form.to
        let isBusy = !isPast && ledger.upcoming.contains { $0.id != form.id && $0.from <= day && day <= $0.to }
        let isBad = isBad(day, isInRange: isInRange)

        return Button { select(day) } label: {
            Text("\(day.components.day)")
                .monospacedDigit()
                .fontWeight(isEdge ? .semibold : .regular)
                .foregroundStyle(isEdge ? Theme.background : isBad && isInRange ? Theme.red : isDisabled || isBad ? Theme.mute : Theme.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background {
                    if isEdge {
                        Circle().fill(isBad ? Theme.red : Theme.ink).frame(width: 38, height: 38)
                    }
                }
                .background {
                    if isInRange && isLong {
                        HStack(spacing: 0) {
                            isStart ? Color.clear : band(isBad)
                            isEnd ? Color.clear : band(isBad)
                        }
                        .frame(height: 38)
                    }
                }
                .overlay(alignment: .bottom) {
                    if isBusy {
                        Circle().fill(isEdge ? Theme.background : Theme.mute).frame(width: 4, height: 4).padding(.bottom, 5)
                    }
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(day.fullText + (isBusy ? ", another trip" : ""))
        .accessibilityAddTraits(isEdge ? .isSelected : [])
    }

    private func band(_ isBad: Bool) -> Color {
        isBad ? Theme.redFill : Theme.fill
    }

    /// Over the limit, or shared with another trip that this one overlaps.
    private func isBad(_ day: Day, isInRange: Bool) -> Bool {
        guard let check, let from = form.from, day >= from else { return false }
        if day > check.lastAllowedDay { return true }
        return isInRange && check.clashes.contains { $0.trip.from <= day && day <= $0.trip.to }
    }
}
