import Foundation
import Testing
@testable import VisaDaysCore

@Suite("Rule 5: electronic visa")
struct VisaTests {
    /// 60 days with an electronic visa.
    let thailand = trip("thailand", "01 Mar 2027", "29 Apr 2027", visaDays: 60)

    @Test func theVisaReplacesTheDaysPerEntryForOneTrip() {
        let next = trip("thailand", "01 Jul 2027", "09 Aug 2027")
        let plan = ledger("01 Jan 2027", trips: [thailand, next])
        let check = plan.check(TripDraft(thailand))
        #expect(check?.allowed == 60)
        #expect(check?.over == 0)
        #expect(check?.lastAllowedDay == day("29 Apr 2027"))
        #expect(plan.check(TripDraft(next))?.allowed == 30)
        #expect(plan.allowance(in: area("thailand")) == Allowance(used: 0, left: 30))
    }

    @Test func aTripLongerThanTheVisaIsOver() {
        let check = ledger("01 Jan 2027").check(TripDraft(trip("thailand", "01 Mar 2027", "01 May 2027", visaDays: 60)))
        #expect(check?.over == 2)
    }

    @Test func theLimitMovesWithTheTrip() {
        let check = ledger("01 Jan 2027").check(TripDraft(trip("thailand", "11 Mar 2027", "09 May 2027", visaDays: 60)))
        #expect(check?.lastAllowedDay == day("09 May 2027"))
    }

    @Test func theCurrentStayUsesTheVisa() {
        let state = ledger("31 Mar 2027", trips: [thailand], at: here("TH", since: "01 Mar 2027"))
        #expect(state.currentStay == CurrentStay(
            start: day("01 Mar 2027"), leaveBy: day("29 Apr 2027"), used: 31, allowed: 60, left: 29, exceeded: false, hasVisa: true
        ))
        let reminders = ReminderPlan(area: area("thailand"), stay: state.currentStay!, today: state.today).reminders
        #expect(reminders.map(\.day) == [day("15 Apr 2027"), day("22 Apr 2027")])
        #expect(state.check(TripDraft(thailand))?.over == 0)
    }

    @Test(arguments: [
        // Early, up to a week. Before that it is a visa-free stay.
        ("21 Feb 2027", 30), ("22 Feb 2027", 60), ("28 Feb 2027", 60),
        ("01 Mar 2027", 60), ("05 Mar 2027", 60), ("29 Apr 2027", 60), ("30 Apr 2027", 30)
    ])
    func arrivingEarlyOrLateKeepsTheVisa(arrival: String, allowed: Int) {
        let stay = ledger(arrival, trips: [thailand], at: here("TH", since: arrival)).currentStay
        #expect(stay?.allowed == allowed)
        #expect(stay?.leaveBy == day(arrival) + allowed - 1)
    }

    @Test func daysAreCountedFromTheActualArrival() {
        // Two days early, so the planned trip is two days too long.
        let state = ledger("02 Mar 2027", trips: [thailand], at: here("TH", since: "27 Feb 2027"))
        #expect(state.currentStay?.leaveBy == day("27 Apr 2027"))
        #expect(state.check(TripDraft(thailand))?.over == 2)
    }

    @Test func stayingLongerThanPlannedKeepsTheVisa() {
        let short = trip("thailand", "01 Mar 2027", "10 Apr 2027", visaDays: 60)
        let stay = ledger("20 Apr 2027", trips: [short], at: here("TH", since: "01 Mar 2027")).currentStay
        #expect(stay?.leaveBy == day("29 Apr 2027"))
        #expect(ledger("30 Apr 2027", trips: [short], at: here("TH", since: "01 Mar 2027")).currentStay?.exceeded == true)
    }

    @Test func theVisaCoversOneEntry() {
        // Out to Laos and back during the same trip.
        let past = [trip("thailand", "01 Mar 2027", "20 Mar 2027")]
        let state = ledger("25 Mar 2027", past: past, trips: [thailand], at: here("TH", since: "25 Mar 2027", elsewhereUntil: "25 Mar 2027"))
        #expect(state.currentStay?.allowed == 30)
        #expect(state.check(TripDraft(thailand))?.lastAllowedDay == day("23 Apr 2027"))
    }

    @Test func theNextStayIsVisaFreeAgain() {
        let past = [trip("thailand", "01 Mar 2027", "29 Apr 2027")]
        let away = ledger("10 May 2027", past: past, trips: [thailand], at: here("TR", since: "29 Apr 2027"))
        #expect(away.allowance(in: area("thailand")).left == 30)
        #expect(away.check(TripDraft(trip("thailand", "01 Jun 2027", "30 Jun 2027")))?.allowed == 30)
        let back = ledger("01 Jun 2027", past: past, trips: [thailand], at: here("TH", since: "01 Jun 2027", elsewhereUntil: "01 Jun 2027"))
        #expect(back.currentStay?.allowed == 30)
    }

    @Test func aVisaCanBeAddedAfterArrival() {
        let visaFree = trip("thailand", "01 Mar 2027", "30 Mar 2027")
        let state = ledger("10 Mar 2027", trips: [visaFree], at: here("TH", since: "01 Mar 2027"))
        #expect(state.check(TripDraft(visaFree))?.allowed == 30)
        var longer = visaFree
        longer.to = day("29 Apr 2027")
        longer.visaDays = 60
        #expect(state.check(TripDraft(longer))?.allowed == 60)
        #expect(state.check(TripDraft(longer))?.over == 0)
    }

    @Test func aVisaTripLaterInAVisaFreeStayIsANewEntry() {
        let state = ledger("10 Mar 2027", at: here("TH", since: "01 Mar 2027"))
        let later = trip("thailand", "30 Mar 2027", "28 May 2027", visaDays: 60)
        #expect(state.check(TripDraft(later))?.allowed == 60)
        // Without leaving, the stay is still visa-free.
        let stayed = ledger("31 Mar 2027", trips: [later], at: here("TH", since: "01 Mar 2027"))
        #expect(stayed.currentStay?.exceeded == true)
    }

    @Test func otherTripsSeeTheLongerStay() {
        // The stay reaches the next trip only with the visa. The shared day is allowed.
        let turkey = trip("turkey", "29 Apr 2027", "20 May 2027")
        let state = ledger("10 Mar 2027", trips: [thailand, turkey], at: here("TH", since: "01 Mar 2027"))
        #expect(state.check(TripDraft(turkey))?.clashes.isEmpty == true)
        #expect(state.check(TripDraft(turkey))?.allowed == 90)
    }

    @Test func aVisaIsIgnoredWhereDaysAreCountedWithinAPeriod() {
        let serbia = trip("serbia", "01 Mar 2027", "29 Jun 2027", visaDays: 200)
        #expect(ledger("01 Jan 2027").check(TripDraft(serbia))?.allowed == 90)
        let stay = ledger("01 Mar 2027", trips: [serbia], at: here("RS", since: "01 Mar 2027")).currentStay
        #expect(stay?.allowed == 90)
        #expect(stay?.hasVisa == false)
    }

    @Test func shiftedTripsKeepTheirVisa() throws {
        let earlier = TripDraft(trip("turkey", "01 Feb 2027", "05 Mar 2027"))
        let plan = ledger("01 Jan 2027", trips: [thailand])
        let check = try #require(plan.check(earlier))
        let shift = try #require(plan.shiftPlan(for: earlier, clashes: check.clashes))
        #expect(shift.applied(to: [thailand]).map(\.visaDays) == [60])
    }

    @Test func tripsSavedWithoutAVisaFieldStillLoad() throws {
        var saved = try JSONSerialization.jsonObject(with: JSONEncoder().encode(thailand)) as! [String: Any]
        #expect(saved.removeValue(forKey: "visaDays") as? Int == 60)
        let old = try JSONDecoder().decode(Trip.self, from: JSONSerialization.data(withJSONObject: saved))
        #expect(old.visaDays == nil)
        #expect(old.id == thailand.id && old.from == thailand.from && old.to == thailand.to)
    }
}
