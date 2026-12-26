import Foundation
import VisaDaysCore

/// The contents of the trip editor.
struct TripForm {
    enum Kind {
        case past, future
    }

    let id: UUID
    let kind: Kind
    let isNew: Bool
    var areaID: String? {
        // A visa is for one country.
        didSet { if areaID != oldValue { hasVisa = false } }
    }
    var town = ""
    var hasVisa = false {
        didSet { if !hasVisa { visaText = "" } }
    }
    /// The days allowed by the visa, as typed.
    var visaText = ""
    var from: Day?
    var to: Day?

    init(kind: Kind) {
        id = UUID()
        self.kind = kind
        isNew = true
    }

    init(_ trip: Trip, kind: Kind) {
        id = trip.id
        self.kind = kind
        isNew = false
        areaID = trip.areaID
        town = trip.town
        from = trip.from
        to = trip.to
        hasVisa = trip.visaDays != nil
        visaText = trip.visaDays.map(String.init) ?? ""
    }

    var visaDays: Int? {
        guard kind == .future, hasVisa, let days = Int(visaText), days > 0 else { return nil }
        return days
    }

    /// Only for future trips to areas that count days per entry. Elsewhere it depends on the visa
    /// whether its days use up the visa-free ones.
    func offersVisa(in list: AreaList) -> Bool {
        kind == .future && areaID.flatMap { list.area(id: $0) }?.ruleType == .perEntry
    }

    var trip: Trip? {
        guard let areaID, let from, let to else { return nil }
        return Trip(id: id, areaID: areaID, town: town.trimmingCharacters(in: .whitespaces), from: from, to: to, visaDays: visaDays)
    }

    /// Nil for past trips, which have no limit, and until a country and a first day are chosen.
    func check(in ledger: Ledger) -> TripCheck? {
        guard kind == .future, let areaID, let from else { return nil }
        return ledger.check(TripDraft(id: id, areaID: areaID, from: from, to: to, visaDays: visaDays))
    }
}

/// What the editor says below the calendar, and whether the trip can be saved.
struct TripVerdict {
    var canSave = false
    var isProblem = false
    var title: String
    var detail: String?
    /// Set when saving also moves later trips.
    var shift: ShiftPlan?

    init(form: TripForm, check: TripCheck?, ledger: Ledger) {
        guard let areaID = form.areaID, let area = ledger.list.area(id: areaID) else {
            title = "Choose a country"
            return
        }
        if form.hasVisa, form.offersVisa(in: ledger.list), form.visaDays == nil {
            title = "Enter the days your visa allows"
            detail = "They replace the \(area.daysAllowed) visa-free days for this trip"
            return
        }
        guard let from = form.from else {
            title = "Choose the first day"
            return
        }
        guard let check else {
            guard let to = form.to else {
                title = "Choose the last day"
                return
            }
            canSave = true
            title = (to - from + 1).dayText
            detail = "Both the first and last days count"
            return
        }
        guard let to = form.to else {
            if check.allowed > 0 {
                title = "\(check.allowed.dayText) available"
                detail = "From \(check.from.shortText) until \(check.lastAllowedDay.fullText)"
            } else {
                title = "No days available"
                detail = "Entering \(area.name) on \(check.from.shortText) would exceed the limit"
            }
            return
        }

        func name(_ trip: Trip) -> String { ledger.list.area(id: trip.areaID)?.name ?? "another trip" }
        let draft = TripDraft(id: form.id, areaID: areaID, from: from, to: to, visaDays: form.visaDays)
        let plan = ledger.shiftPlan(for: draft, clashes: check.clashes)

        if let clash = check.clashes.first {
            isProblem = true
            if check.over > 0 {
                title = "\(check.over.dayText) over the limit"
                detail = "Also overlaps \(name(clash.trip)) by \(clash.sharedDays.dayText)."
                    + (plan == nil ? "" : " Shorten this trip, then you can shift later trips.")
            } else if let plan {
                canSave = true
                shift = plan
                title = "Overlaps \(name(plan.first)) by \(clash.sharedDays.dayText)"
                detail = "Shift all later trips by \(plan.days.dayText)? \(name(plan.first)) would then start on \(to.fullText)."
            } else {
                title = "Overlaps \(name(clash.trip)) by \(clash.sharedDays.dayText)"
                detail = "Only one shared travel day is allowed"
            }
        } else if check.over > 0 {
            isProblem = true
            title = "\(check.over.dayText) over the limit"
            detail = "\(check.length.dayText) planned, \(check.allowed) available"
        } else {
            canSave = true
            title = "\(check.length.dayText), fits"
            detail = "\(check.allowed) available, \(check.left) left after"
        }
    }
}
