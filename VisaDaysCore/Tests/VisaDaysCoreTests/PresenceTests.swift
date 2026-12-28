import Foundation
import Testing
@testable import VisaDaysCore

@Suite("Location checks")
struct PresenceTests {
    /// Plays location checks in order and returns the final state.
    func play(_ checks: [(String, String)]) -> (presence: Presence, past: [Trip]) {
        var presence: Presence?
        var past: [Trip] = []
        for (country, date) in checks {
            let result = Presence.recording(countryCode: country, on: day(date), after: presence, in: appList)
            presence = result.presence
            if let finished = result.finished { past.append(finished) }
        }
        return (presence!, past)
    }

    func days(_ trips: [Trip]) -> [String] {
        trips.map { "\($0.areaID) \($0.from.iso) \($0.to.iso)" }
    }

    @Test func missedDaysInOneAreaAreCounted() {
        let state = play([("RS", "01 Dec 2026"), ("RS", "10 Dec 2026")])
        #expect(state.past.isEmpty)
        #expect(ledger("10 Dec 2026", at: state.presence).currentStay?.used == 10)
    }

    @Test func missedDaysBetweenAreasAreNotCounted() {
        let state = play([("RS", "01 Dec 2026"), ("RS", "05 Dec 2026"), ("ME", "10 Dec 2026")])
        #expect(days(state.past) == ["serbia 2026-12-01 2026-12-05"])
        #expect(ledger("10 Dec 2026", past: state.past, at: state.presence).currentStay?.used == 1)
    }

    @Test func movingInsideSchengenIsOneStay() {
        let state = play([("FR", "01 Dec 2026"), ("DE", "04 Dec 2026"), ("PL", "10 Dec 2026")])
        #expect(state.past.isEmpty)
        #expect(state.presence.countryCode == "PL")
        #expect(state.presence.from == day("01 Dec 2026"))
    }

    @Test func aCountryOutsideTheListCountsNowhereButEndsTheStay() {
        #expect(appList.area(countryCode: "GB") == nil)
        let abroad = play([("TH", "01 Mar 2027"), ("TH", "30 Mar 2027"), ("GB", "30 Mar 2027")])
        let state = ledger("30 Mar 2027", past: abroad.past, at: abroad.presence)
        #expect(state.currentArea == nil)
        #expect(state.currentStay == nil)

        let back = play([("TH", "01 Mar 2027"), ("TH", "30 Mar 2027"), ("GB", "30 Mar 2027"), ("TH", "31 Mar 2027")])
        #expect(days(back.past) == ["thailand 2027-03-01 2027-03-30"])
        #expect(ledger("31 Mar 2027", past: back.past, at: back.presence).currentStay?.leaveBy == day("29 Apr 2027"))
    }
}

@Suite("Reminders")
struct ReminderTests {
    func reminders(_ today: String, _ country: String, since: String) -> [String] {
        let state = ledger(today, at: here(country, since: since))
        return ReminderPlan(area: state.currentArea!, stay: state.currentStay!, today: state.today)
            .reminders.map { "\($0.daysLeft) \($0.day.iso)" }
    }

    @Test func twoRemindersBeforeTheLastDay() {
        #expect(reminders("09 Oct 2026", "RS", since: "09 Oct 2026") == ["14 2026-12-23", "7 2026-12-30"])
    }

    @Test func passedRemindersAreDropped() {
        #expect(reminders("24 Dec 2026", "RS", since: "09 Oct 2026") == ["7 2026-12-30"])
        #expect(reminders("31 Dec 2026", "RS", since: "09 Oct 2026") == [])
        #expect(reminders("07 Jan 2027", "RS", since: "09 Oct 2026") == [])
    }

    @Test func aStayThatNeverHadFourteenDaysLeftSkipsThatReminder() {
        #expect(area("hong-kong").daysAllowed == 14)
        #expect(reminders("01 Mar 2027", "HK", since: "01 Mar 2027") == ["7 2027-03-07"])
    }

    @Test func aReminderIsNeverSentTwice() {
        let utc = TimeZone(identifier: "UTC")!
        let reminder = ReminderPlan.Reminder(id: "serbia-7", daysLeft: 7, day: day("30 Dec 2026"))
        let midnight = Date(timeIntervalSince1970: Double(day("30 Dec 2026").number) * 86_400)

        let before = ReminderSchedule([reminder], planned: [:], now: midnight, timeZone: utc)
        #expect(before.pending.map(\.date) == [midnight.addingTimeInterval(10 * 3_600)])

        let after = midnight.addingTimeInterval(11 * 3_600)
        #expect(ReminderSchedule([reminder], planned: before.planned, now: after, timeZone: utc).pending.isEmpty)
        #expect(ReminderSchedule([reminder], planned: [:], now: after, timeZone: utc).pending.count == 1)

        // Also covers reminders planned by an older version of the app.
        let cancelled = ReminderSchedule([], planned: before.planned, now: midnight, timeZone: utc)
        #expect(cancelled.planned.isEmpty)
    }
}

@Suite("Dates and the areas list")
struct DataTests {
    @Test func datesSurviveARoundTrip() {
        for number in stride(from: -200_000, through: 200_000, by: 37) {
            let c = Day(number: number).components
            #expect(Day(year: c.year, month: c.month, day: c.day).number == number)
        }
        #expect(day("01 Jan 1970").number == 0)
        #expect(day("24 Dec 2026").weekday == 3)
        #expect(Day(iso: "2027-02-29") == nil)
        #expect(Day(iso: "2028-02-29") != nil)
    }

    @Test func noCountryBelongsToTwoAreas() {
        let codes = appList.areas.flatMap(\.countryCodes)
        #expect(Set(codes).count == codes.count)
    }

    @Test func conditionsFitInOneRow() {
        for area in appList.areas {
            #expect((area.condition?.count ?? 0) <= 28, "\(area.name)")
        }
        #expect(area("montenegro").condition == nil)
        #expect(area("thailand").condition == "2 land entries per year")
    }

    @Test func excludedCountriesAreNotInTheList() {
        for code in ["BY", "IR", "RU", "BN", "SZ", "KZ", "KG", "YT", "MN", "MZ", "NA", "NP", "RW", "SN", "TJ", "TM", "UZ", "HT", "LB", "AZ", "CO", "GT", "HN"] {
            #expect(appList.area(countryCode: code) == nil)
        }
    }

    @Test func everyAreaHasAFlag() {
        let flags = repository.appending(path: "VisaDays/Assets.xcassets/Flags")
        for area in appList.areas {
            let code = area.countryCodes.count > 1 ? "EU" : area.countryCodes[0]
            #expect(FileManager.default.fileExists(atPath: flags.appending(path: "\(code).imageset").path), "\(area.name)")
        }
    }

    @Test func everySourceIsAWebLink() {
        #expect(appList.areas.allSatisfy { $0.sourceUrl.scheme == "https" })
    }
}
