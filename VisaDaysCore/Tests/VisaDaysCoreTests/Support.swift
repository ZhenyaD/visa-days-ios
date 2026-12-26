import Foundation
@testable import VisaDaysCore

/// Reads dates the way the spec writes them, e.g. "01 Mar 2027".
func day(_ text: String) -> Day {
    let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    let parts = text.split(separator: " ")
    return Day(year: Int(parts[2])!, month: months.firstIndex(of: String(parts[1]))! + 1, day: Int(parts[0])!)
}

func trip(_ area: String, _ from: String, _ to: String, town: String = "", visaDays: Int? = nil) -> Trip {
    Trip(areaID: area, town: town, from: day(from), to: day(to), visaDays: visaDays)
}

func here(_ country: String, since from: String, elsewhereUntil: String? = nil) -> Presence {
    Presence(countryCode: country, from: day(from), lastSeen: day(from), elsewhereUntil: elsewhereUntil.map(day))
}

let repository = URL(filePath: #filePath)
    .deletingLastPathComponent().deletingLastPathComponent()
    .deletingLastPathComponent().deletingLastPathComponent()

/// The list that ships with the app, so the tests also check its contents.
let appList: AreaList = {
    let file = repository.appending(path: "data/visa-free-areas.json")
    return try! AreaList(json: Data(contentsOf: file))
}()

func area(_ id: String) -> VisaArea { appList.area(id: id)! }

func ledger(_ today: String, past: [Trip] = [], trips: [Trip] = [], at presence: Presence? = nil) -> Ledger {
    Ledger(today: day(today), list: appList, past: past, trips: trips, presence: presence)
}
