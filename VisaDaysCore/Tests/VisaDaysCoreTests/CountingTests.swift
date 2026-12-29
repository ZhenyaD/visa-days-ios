import Testing
@testable import VisaDaysCore

@Suite("Rule 1: days within a period")
struct RollingWindowTests {
    let winter = trip("schengen", "01 Jan 2027", "31 Mar 2027")

    @Test func ninetyDaysAreUsedOnTheLastLegalDay() {
        let stay = ledger("31 Mar 2027", at: here("DE", since: "01 Jan 2027")).currentStay
        #expect(stay == CurrentStay(start: day("01 Jan 2027"), leaveBy: day("31 Mar 2027"), used: 90, allowed: 90, left: 0, exceeded: false, hasVisa: false))
    }

    @Test func aReturnIsPossibleOnlyWhenOldDaysDropOut() {
        for date in ["01 Jun 2027", "29 Jun 2027"] {
            #expect(ledger(date, past: [winter]).allowance(in: area("schengen")).left == 0)
        }
        #expect(ledger("30 Jun 2027", past: [winter]).allowance(in: area("schengen")).left == 1)
        let check = ledger("01 Apr 2027", past: [winter])
            .check(TripDraft(trip("schengen", "30 Jun 2027", "27 Sep 2027")))
        #expect(check?.over == 0)
        #expect(check?.lastAllowedDay == day("27 Sep 2027"))
    }

    @Test func aTripWithNoDaysAvailableIsOver() {
        let check = ledger("01 Apr 2027", past: [winter]).check(TripDraft(trip("schengen", "01 Jun 2027", "02 Jun 2027")))
        #expect(check?.allowed == 0)
        #expect(check?.over == 2)
    }

    @Test(arguments: [
        ("24 Dec 2026", 77, 13, false), ("30 Dec 2026", 83, 7, false),
        ("06 Jan 2027", 90, 0, false), ("07 Jan 2027", 91, 0, true)
    ])
    func serbiaCountsDownToTheLimit(date: String, used: Int, left: Int, exceeded: Bool) {
        let stay = ledger(date, at: here("RS", since: "09 Oct 2026")).currentStay
        #expect(stay == CurrentStay(start: day("09 Oct 2026"), leaveBy: day("06 Jan 2027"), used: used, allowed: 90, left: left, exceeded: exceeded, hasVisa: false))
    }

    @Test func aShorterPeriodComesFromTheList() {
        let bosnia = area("bosnia-and-herzegovina")
        let past = [trip("bosnia-and-herzegovina", "01 Jan 2027", "30 Jan 2027")]
        #expect(ledger("01 Mar 2027", past: past).allowance(in: bosnia).left == 0)
        #expect(ledger("02 Mar 2027", past: past).allowance(in: bosnia).left == 1)
        #expect(ledger("31 Mar 2027", past: past).allowance(in: bosnia).left == 30)
    }

    @Test func daysLeftComeBackOneByOne() {
        // The first day drops out on 28 Aug 2027, the last on 10 Sep 2027.
        let past = [trip("moldova", "01 Mar 2027", "14 Mar 2027")]
        let firstBack = day("28 Aug 2027")
        for offset in -167...30 {
            let state = Ledger(today: firstBack + offset, list: appList, past: past, trips: [], presence: nil)
            let expected = min(90, 76 + max(0, offset + 1))
            #expect(state.allowance(in: area("moldova")) == Allowance(used: 90 - expected, left: expected))
        }
    }

    @Test func daysLeftComeBackAfterSeveralTrips() {
        let past = [
            trip("schengen", "02 Jan 2027", "07 Jan 2027"), trip("schengen", "03 Feb 2027", "15 Feb 2027"),
            trip("schengen", "20 May 2027", "03 Jun 2027")
        ]
        let expected = [
            ("03 Jun 2027", 56), ("30 Jun 2027", 56), ("01 Jul 2027", 57), ("06 Jul 2027", 62), ("01 Aug 2027", 62),
            ("02 Aug 2027", 63), ("14 Aug 2027", 75), ("15 Nov 2027", 75), ("16 Nov 2027", 76), ("30 Nov 2027", 90)
        ]
        for (date, left) in expected {
            #expect(ledger(date, past: past).allowance(in: area("schengen")).left == left, "\(date)")
        }
    }

    @Test func daysLeftNeverPromiseMoreThanTheRuleAllows() {
        let past = [
            trip("schengen", "02 Jan 2027", "07 Jan 2027"), trip("schengen", "03 Feb 2027", "15 Apr 2027"),
            trip("schengen", "20 May 2027", "10 Jun 2027")
        ]
        for offset in 0...250 {
            let today = day("11 Jun 2027") + offset
            let left = Ledger(today: today, list: appList, past: past, trips: [], presence: nil).allowance(in: area("schengen")).left
            let longest = Counting.longestStay(in: area("schengen"), from: today, ranges: past.map { $0.from...$0.to })
            #expect(left <= longest)
            #expect((left == 0) == (longest == 0))
        }
    }

    @Test func pastDaysInTheCurrentCountryCount() {
        let stay = ledger("24 Dec 2026", past: [trip("serbia", "09 Oct 2026", "23 Dec 2026")], at: here("RS", since: "24 Dec 2026")).currentStay
        #expect(stay?.used == 77)
        #expect(stay?.leaveBy == day("06 Jan 2027"))
    }

    @Test func overlappingPastTripsCountEachDayOnce() {
        let past = [trip("serbia", "01 Dec 2026", "10 Dec 2026"), trip("serbia", "05 Dec 2026", "12 Dec 2026")]
        #expect(ledger("24 Dec 2026", past: past).allowance(in: area("serbia")).used == 12)
    }

    @Test func enteringWithNoDaysLeftIsExceededFromTheFirstDay() {
        let stay = ledger("01 Jun 2027", past: [winter], at: here("FR", since: "01 Jun 2027")).currentStay
        #expect(stay?.exceeded == true)
        #expect(stay?.leaveBy == day("31 May 2027"))
    }
}

@Suite("Rule 2: days per entry")
struct PerEntryTests {
    let first = trip("thailand", "01 Mar 2027", "30 Mar 2027")

    @Test func theLimitStartsOnTheDayOfEntry() {
        #expect(ledger("01 Mar 2027", at: here("TH", since: "01 Mar 2027")).currentStay?.leaveBy == day("30 Mar 2027"))
    }

    @Test func aNewEntryRestartsTheCount() {
        let stay = ledger("02 Apr 2027", past: [first], at: here("TH", since: "02 Apr 2027", elsewhereUntil: "02 Apr 2027")).currentStay
        #expect(stay?.leaveBy == day("01 May 2027"))
        #expect(stay?.used == 1)
    }

    @Test(arguments: ["30 Mar 2027", "31 Mar 2027"])
    func aVisaRunRestartsTheCount(lastDayInLaos: String) {
        let stay = ledger("31 Mar 2027", past: [first], at: here("TH", since: "31 Mar 2027", elsewhereUntil: lastDayInLaos)).currentStay
        #expect(stay?.leaveBy == day("29 Apr 2027"))
    }

    @Test func touchingStaysAreOneStay() {
        let past = [trip("thailand", "01 Mar 2027", "10 Mar 2027")]
        let stay = ledger("15 Mar 2027", past: past, at: here("TH", since: "11 Mar 2027")).currentStay
        #expect(stay?.start == day("01 Mar 2027"))
        #expect(stay?.leaveBy == day("30 Mar 2027"))
    }

    @Test func missedDaysAddedByTheUserJoinTheStayAfterAnotherCountry() {
        let past = [trip("thailand", "10 Jan 2027", "11 Jan 2027")]
        let stay = ledger("12 Jan 2027", past: past, at: here("TH", since: "12 Jan 2027", elsewhereUntil: "10 Jan 2027")).currentStay
        #expect(stay?.start == day("10 Jan 2027"))
    }

    @Test func earlierStaysDoNotReduceTheAllowance() {
        #expect(ledger("31 Mar 2027", past: [first]).allowance(in: area("thailand")) == Allowance(used: 0, left: 30))
    }
}

@Suite("Rules 3 and 4: future trips")
struct TripTests {
    let budva = trip("montenegro", "04 Jan 2027", "20 Jan 2027", town: "Budva")
    let phuket = trip("thailand", "01 Feb 2027", "02 Mar 2027", town: "Phuket")
    let belgrade = trip("serbia", "03 Mar 2027", "09 Mar 2027", town: "Belgrade")
    let barcelona = trip("schengen", "10 Mar 2027", "30 Apr 2027", town: "Barcelona")

    var plan: Ledger {
        ledger(
            "24 Dec 2026", past: [trip("schengen", "10 Sep 2026", "09 Oct 2026")],
            trips: [barcelona, budva, phuket, belgrade], at: here("RS", since: "09 Oct 2026")
        )
    }

    @Test func tripsAreInDateOrder() {
        #expect(plan.upcoming == [budva, phuket, belgrade, barcelona])
    }

    @Test func eachTripIsCheckedAgainstEverythingBeforeIt() throws {
        let checks = try plan.upcoming.map { try #require(plan.check(TripDraft($0))) }
        #expect(checks.map(\.length) == [17, 30, 7, 52])
        #expect(checks.map(\.allowed) == [90, 30, 2, 90])
        #expect(checks.map(\.over) == [0, 0, 5, 0])
        #expect(checks.allSatisfy { $0.clashes.isEmpty })
    }

    @Test func aTravelDayCountsInBothCountries() {
        let past = [trip("montenegro", "10 Apr 2027", "15 Apr 2027")]
        let state = ledger("15 Apr 2027", past: past, at: here("IT", since: "15 Apr 2027", elsewhereUntil: "15 Apr 2027"))
        #expect(state.currentStay?.used == 1)
        #expect(state.allowance(in: area("montenegro")).used == 6)
    }

    @Test func oneSharedDayIsAllowedAndTwoAreNot() {
        let schengen = TripDraft(trip("schengen", "15 Apr 2027", "20 Apr 2027"))
        #expect(ledger("01 Apr 2027", trips: [trip("montenegro", "10 Apr 2027", "15 Apr 2027")]).check(schengen)?.clashes.isEmpty == true)
        #expect(ledger("01 Apr 2027", trips: [trip("montenegro", "10 Apr 2027", "16 Apr 2027")]).check(schengen)?.clashes.first?.sharedDays == 2)
    }

    @Test func anOverlapWithAnEarlierTripCannotBeShifted() throws {
        let turkey = TripDraft(trip("turkey", "15 Jan 2027", "25 Jan 2027"))
        let check = try #require(plan.check(turkey))
        #expect(check.clashes == [.init(trip: budva, sharedDays: 6)])
        #expect(plan.shiftPlan(for: turkey, clashes: check.clashes) == nil)
    }

    @Test func laterTripsMoveTogether() throws {
        var longer = phuket
        longer.from = day("04 Feb 2027")
        longer.to = day("05 Mar 2027")
        let check = try #require(plan.check(TripDraft(longer)))
        let shift = try #require(plan.shiftPlan(for: TripDraft(longer), clashes: check.clashes))
        let moved = shift.applied(to: plan.upcoming)
        #expect(shift.first == belgrade)
        #expect(moved.map(\.from) == [day("04 Jan 2027"), day("01 Feb 2027"), day("05 Mar 2027"), day("12 Mar 2027")])
        #expect(moved.map(\.to) == [day("20 Jan 2027"), day("02 Mar 2027"), day("11 Mar 2027"), day("02 May 2027")])
    }

    @Test func aTripThatExtendsTheCurrentEntrySharesItsLimit() {
        let state = ledger("10 Mar 2027", at: here("TH", since: "01 Mar 2027"))
        #expect(state.check(TripDraft(trip("thailand", "20 Mar 2027", "10 Apr 2027")))?.allowed == 11)
        #expect(state.check(TripDraft(trip("thailand", "02 Apr 2027", "10 Apr 2027")))?.allowed == 30)
    }

    @Test func aPlannedVisaRunIsANewEntry() {
        let run = trip("malaysia", "20 Mar 2027", "21 Mar 2027")
        let state = ledger("10 Mar 2027", trips: [run], at: here("TH", since: "01 Mar 2027"))
        #expect(state.check(TripDraft(trip("thailand", "21 Mar 2027", "10 Apr 2027")))?.allowed == 30)
    }

    @Test func aDelayedDepartureShortensThePlannedTrip() {
        let state = ledger("06 Jan 2027", trips: [budva], at: here("RS", since: "09 Oct 2026"))
        let check = state.check(TripDraft(budva))
        #expect(check?.from == day("06 Jan 2027"))
        #expect(check?.length == 15)
    }

    @Test func aLateArrivalDoesNotAddDaysToTheAllowance() {
        let planned = trip("thailand", "01 Mar 2027", "30 Mar 2027")
        let state = ledger("05 Mar 2027", trips: [planned], at: here("TH", since: "03 Mar 2027", elsewhereUntil: "03 Mar 2027"))
        let check = state.check(TripDraft(planned))
        #expect(check?.allowed == 30)
        #expect(check?.length == 28)
    }

    @Test func tripsWorkWithoutLocation() {
        let state = ledger("24 Dec 2026", trips: [budva])
        #expect(state.currentStay == nil)
        #expect(state.check(TripDraft(budva))?.allowed == 90)
    }

    /// Checks a saved trip again on every day of a stay in Montenegro that began on 01 Jan 2027.
    /// The stay only grows through location checks. The trip itself is never edited.
    private func checks(of saved: Trip, among trips: [Trip], from first: String, to last: String) throws -> [TripCheck] {
        var presence = here("ME", since: "01 Jan 2027")
        return try (day(first).number...day(last).number).map { number in
            let today = Day(number: number)
            presence = Presence.recording(countryCode: "ME", on: today, after: presence, in: appList).presence
            let state = Ledger(today: today, list: appList, past: [], trips: trips + [saved], presence: presence)
            return try #require(state.check(TripDraft(saved)))
        }
    }

    @Test func aReturnAfterALongAbsenceStillFitsWhenAllDaysAreUsed() throws {
        let away = [trip("serbia", "31 Mar 2027", "23 Jun 2027"), trip("moldova", "23 Jun 2027", "10 Sep 2027")]
        let back = trip("montenegro", "10 Sep 2027", "08 Dec 2027")
        let results = try checks(of: back, among: away, from: "16 Mar 2027", to: "31 Mar 2027")
        #expect(results.allSatisfy { $0.length == 90 && $0.allowed == 90 && $0.over == 0 })
    }

    @Test func aSavedTripGoesOverWhenTheCurrentStayGetsLonger() throws {
        let away = [trip("serbia", "17 Mar 2027", "25 Apr 2027"), trip("moldova", "25 Apr 2027", "25 May 2027")]
        let back = trip("montenegro", "26 May 2027", "08 Jun 2027")
        let results = try checks(of: back, among: away, from: "16 Mar 2027", to: "31 Mar 2027")
        // It fits until the planned departure. Then every extra day takes one day from it.
        #expect(results.map(\.over) == [0] + Array(0...14))
    }
}
