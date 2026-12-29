import Foundation

/// The stay in progress.
public struct CurrentStay: Equatable, Sendable {
    public let start: Day
    /// The last legal day.
    public let leaveBy: Day
    public let used: Int
    /// The days allowed for this stay: the area's own number, or the one from an electronic visa.
    public let allowed: Int
    /// Days left after today.
    public let left: Int
    public let exceeded: Bool
    public let hasVisa: Bool
}

/// An area the user is not in.
public struct Allowance: Equatable, Sendable {
    public let used: Int
    /// Days allowed minus days used. An unbroken stay from today can be longer,
    /// because old days drop out of the period meanwhile, but it is never shorter.
    public let left: Int
}

/// A trip that is being edited, so the last day can be missing.
public struct TripDraft: Equatable, Sendable {
    public var id: UUID
    public var areaID: String
    public var from: Day
    public var to: Day?
    public var visaDays: Int?

    public init(id: UUID, areaID: String, from: Day, to: Day?, visaDays: Int? = nil) {
        self.id = id
        self.areaID = areaID
        self.from = from
        self.to = to
        self.visaDays = visaDays
    }

    public init(_ trip: Trip) {
        self.init(id: trip.id, areaID: trip.areaID, from: trip.from, to: trip.to, visaDays: trip.visaDays)
    }
}

/// Whether a trip fits.
public struct TripCheck: Equatable, Sendable {
    public struct Clash: Equatable, Sendable {
        public let trip: Trip
        public let sharedDays: Int
    }

    /// The first day that counts. Later than the planned one if the user has not left yet.
    public let from: Day
    public let length: Int
    public let allowed: Int
    /// Other trips that share more than one day with this one.
    public let clashes: [Clash]

    public var left: Int { max(0, allowed - length) }
    public var over: Int { max(0, length - allowed) }
    public var lastAllowedDay: Day { from + allowed - 1 }
}

/// Which later trips to move, and by how many days, so that a trip can be saved.
public struct ShiftPlan: Equatable, Sendable {
    public let first: Trip
    public let days: Int
    public let tripIDs: Set<UUID>

    public func applied(to trips: [Trip]) -> [Trip] {
        trips.map { trip in
            guard tripIDs.contains(trip.id) else { return trip }
            var moved = trip
            moved.from = trip.from + days
            moved.to = trip.to + days
            return moved
        }
    }
}

/// Everything known about the user's days at one moment. Answers all questions the screens ask.
public struct Ledger: Sendable {
    /// How many days before a planned trip the user can arrive and still be on that trip.
    static let earlyArrival = 7

    public let today: Day
    public let list: AreaList
    public let past: [Trip]
    public let trips: [Trip]
    public let presence: Presence?

    public init(today: Day, list: AreaList, past: [Trip], trips: [Trip], presence: Presence?) {
        self.today = today
        self.list = list
        self.past = past
        self.trips = trips
        self.presence = presence
    }

    /// The listed area the user is in. Nil when unknown or not in the list.
    public var currentArea: VisaArea? {
        presence.flatMap { list.area(countryCode: $0.countryCode) }
    }

    /// Trips that have not ended, closest first.
    public var upcoming: [Trip] {
        trips.filter { $0.to >= today }.sorted { ($0.from, $0.to) < ($1.from, $1.to) }
    }

    // MARK: Today

    public var currentStay: CurrentStay? { currentStay(planned: trips) }

    private func currentStay(planned: [Trip]) -> CurrentStay? {
        guard let area = currentArea, let presence else { return nil }
        let arrival = min(presence.from, today)
        let start: Day
        let leaveBy: Day
        let used: Int
        var visaDays: Int?
        if let window = area.window {
            let days = Counting.days(in: pastRanges(area) + [arrival...today])
            var first = arrival
            while days.contains(first.number - 1) { first = first - 1 }
            start = first
            leaveBy = Counting.lastLegalDay(from: first, days: days, allowed: area.daysAllowed, window: window)
            used = Counting.used(on: today, days: days, window: window)
        } else {
            start = entryDay(area, arrival: arrival, elsewhereUntil: presence.elsewhereUntil)
            visaDays = visa(in: area, entry: start, planned: planned)
            leaveBy = start + (visaDays ?? area.daysAllowed) - 1
            used = today - start + 1
        }
        return CurrentStay(
            start: start, leaveBy: leaveBy, used: used, allowed: visaDays ?? area.daysAllowed,
            left: max(0, leaveBy - today), exceeded: today > leaveBy, hasVisa: visaDays != nil
        )
    }

    /// The electronic visa of the stay that began on `entry`. It comes from the planned trip.
    /// A visa covers one entry, so coming back during the same trip is visa-free again.
    private func visa(in area: VisaArea, entry: Day, planned: [Trip]) -> Int? {
        guard let trip = plannedTrip(in: area, entry: entry, planned: planned), let days = trip.visaDays else { return nil }
        let isUsed = past.contains {
            $0.areaID == area.id && $0.from < entry
                && plannedTrip(in: area, entry: $0.from, planned: planned)?.id == trip.id
        }
        return isUsed ? nil : days
    }

    /// The planned trip that an entry belongs to. The user can arrive a little early, or late.
    private func plannedTrip(in area: VisaArea, entry: Day, planned: [Trip]) -> Trip? {
        planned
            .filter { $0.areaID == area.id && $0.from <= entry + Self.earlyArrival && $0.to >= entry }
            .min { abs($0.from - entry) < abs($1.from - entry) }
    }

    public func allowance(in area: VisaArea) -> Allowance {
        guard let window = area.window else { return Allowance(used: 0, left: area.daysAllowed) }
        let used = Counting.used(on: today, days: Counting.days(in: actualRanges(area)), window: window)
        return Allowance(used: used, left: max(0, area.daysAllowed - used))
    }

    /// Rule 2. Past trips that touch the current stay belong to it,
    /// unless the user was in another country between them.
    private func entryDay(_ area: VisaArea, arrival: Day, elsewhereUntil: Day?) -> Day {
        var start = arrival
        for trip in past.filter({ $0.areaID == area.id }).sorted(by: { $0.to > $1.to }) {
            guard trip.to >= start - 1 else { break }
            if let elsewhereUntil, trip.from < elsewhereUntil, trip.to <= elsewhereUntil { break }
            start = min(start, trip.from)
        }
        return start
    }

    // MARK: Future trips

    /// Checks a trip against the past, the current stay and every other trip.
    /// Nil when the area is no longer in the list.
    public func check(_ draft: TripDraft) -> TripCheck? {
        guard let area = list.area(id: draft.areaID) else { return nil }
        let others = upcoming.filter { $0.id != draft.id }
        let edited = Trip(
            id: draft.id, areaID: draft.areaID, from: draft.from, to: draft.to ?? draft.from, visaDays: draft.visaDays
        )
        let planned = trips.filter { $0.id != draft.id } + [edited]
        let current = currentStay(planned: planned)
        let stay = projectedStay(current, with: others + [edited])
        let from = firstCountedDay(of: draft, stay: stay)

        // A visa needs a new entry, unless the user is already on this trip.
        let needsNewEntry = draft.visaDays != nil && current.map {
            plannedTrip(in: area, entry: $0.start, planned: planned)?.id != draft.id
        } ?? true

        let allowed: Int
        if let stay, let current, area.window == nil, stay.areaID == area.id, from <= stay.to + 1, !needsNewEntry,
           !others.contains(where: { $0.from <= from && $0.to <= from }) {
            // The trip continues the current stay, so it is not a new entry.
            allowed = max(0, stay.from + current.allowed - from)
        } else if area.window == nil, let visaDays = draft.visaDays {
            allowed = visaDays
        } else {
            var ranges = pastRanges(area)
            if let stay, stay.areaID == area.id { ranges.append(stay.from...stay.to) }
            for trip in others where trip.areaID == area.id {
                // With location on, days before today are known and the plan for them no longer matters.
                let start = presence == nil ? trip.from : max(trip.from, today)
                ranges.append(start...trip.to)
            }
            allowed = Counting.longestStay(in: area, from: from, ranges: ranges)
        }

        guard let to = draft.to else {
            return TripCheck(from: from, length: 0, allowed: allowed, clashes: [])
        }
        let clashes = others.compactMap { other -> TripCheck.Clash? in
            let shared = min(other.to, to) - max(other.from, from) + 1
            return shared > 1 ? TripCheck.Clash(trip: other, sharedDays: shared) : nil
        }
        return TripCheck(from: from, length: max(0, to - from + 1), allowed: allowed, clashes: clashes)
    }

    /// How to make room for a trip that runs into the next one. The next trip then starts on the
    /// day this one ends, and all later trips move by the same number of days.
    /// Nil when there is nothing to move, or when the trip overlaps an earlier one.
    public func shiftPlan(for draft: TripDraft, clashes: [TripCheck.Clash]) -> ShiftPlan? {
        guard let to = draft.to, let first = clashes.map(\.trip).min(by: { $0.from < $1.from }) else { return nil }
        let saved = trips.first { $0.id == draft.id }
        let reference = min(saved?.from ?? draft.from, draft.from)
        let later = upcoming.filter { $0.id != draft.id && $0.from >= reference }
        guard clashes.allSatisfy({ clash in later.contains { $0.id == clash.trip.id } }) else { return nil }
        return ShiftPlan(
            first: first, days: to - first.from,
            tripIDs: Set(later.filter { $0.from >= first.from }.map(\.id))
        )
    }

    /// Rule 4. The current stay lasts until the next planned trip, but never past the last legal day.
    private func projectedStay(_ stay: CurrentStay?, with trips: [Trip]) -> Trip? {
        guard let area = currentArea, let stay else { return nil }
        let active = trips.first { $0.areaID == area.id && $0.from <= today && $0.to >= today }
        // The user should have left already, so each extra day counts only once it has come.
        let isLate = trips.contains { $0.areaID != area.id && $0.from < today && $0.to >= today }
        let next = isLate ? nil : trips.map(\.from).filter { $0 >= today }.min()
        let until = active?.to ?? next ?? today
        return Trip(areaID: area.id, from: stay.start, to: max(today, min(until, stay.leaveBy)))
    }

    /// The actual location replaces the plan for days that have already passed.
    private func firstCountedDay(of draft: TripDraft, stay: Trip?) -> Day {
        guard draft.from < today, presence != nil else { return draft.from }
        if let stay, stay.areaID == draft.areaID { return max(draft.from, stay.from) }
        return today
    }

    // MARK: Ranges

    private func pastRanges(_ area: VisaArea) -> [ClosedRange<Day>] {
        past.filter { $0.areaID == area.id && $0.from <= $0.to }.map { $0.from...$0.to }
    }

    private func actualRanges(_ area: VisaArea) -> [ClosedRange<Day>] {
        guard let presence, currentArea?.id == area.id else { return pastRanges(area) }
        return pastRanges(area) + [min(presence.from, today)...today]
    }
}
