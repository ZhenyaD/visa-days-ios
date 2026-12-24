import Foundation

/// The rules from "Counting rules and examples" in docs/spec.md, for one area.
enum Counting {
    /// Every day covered by the ranges. A day in two ranges counts once.
    static func days(in ranges: [ClosedRange<Day>]) -> Set<Int> {
        var days = Set<Int>()
        for range in ranges {
            days.formUnion(range.lowerBound.number...range.upperBound.number)
        }
        return days
    }

    /// Days used in the period that ends on `day`, that day included.
    static func used(on day: Day, days: Set<Int>, window: Int) -> Int {
        (day.number - window + 1...day.number).count { days.contains($0) }
    }

    /// Rule 1. The last legal day of an unbroken stay that starts on `start`.
    /// It is the day before `start` when even the first day is over the limit.
    static func lastLegalDay(from start: Day, days: Set<Int>, allowed: Int, window: Int) -> Day {
        var used = used(on: start - 1, days: days, window: window)
        // An unbroken stay reaches the limit after `allowed` days at the latest.
        for offset in 0..<allowed {
            let day = start + offset
            used += 1
            if days.contains(day.number - window) { used -= 1 }
            if used > allowed { return day - 1 }
        }
        return start + allowed - 1
    }

    /// How many days in a row someone could stay if they entered on `start`.
    static func longestStay(in area: VisaArea, from start: Day, ranges: [ClosedRange<Day>]) -> Int {
        guard let window = area.window else { return area.daysAllowed }
        let last = lastLegalDay(from: start, days: days(in: ranges), allowed: area.daysAllowed, window: window)
        return last - start + 1
    }
}
