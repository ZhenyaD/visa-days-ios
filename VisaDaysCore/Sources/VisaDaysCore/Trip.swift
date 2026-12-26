import Foundation

/// A past or future trip. The first and last days both count.
public struct Trip: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var areaID: String
    public var town: String
    public var from: Day
    public var to: Day
    /// Days allowed by an electronic visa. Replaces the days allowed per entry, for this trip only.
    /// Nil for a visa-free trip.
    public var visaDays: Int?

    public init(id: UUID = UUID(), areaID: String, town: String = "", from: Day, to: Day, visaDays: Int? = nil) {
        self.id = id
        self.areaID = areaID
        self.town = town
        self.from = from
        self.to = to
        self.visaDays = visaDays
    }

    public var length: Int { to - from + 1 }
}

/// Where the phone was last seen, and since when.
public struct Presence: Codable, Hashable, Sendable {
    public var countryCode: String
    public var from: Day
    public var lastSeen: Day
    /// The last day the phone was seen in another country. Separates two stays in one area.
    public var elsewhereUntil: Day?

    public init(countryCode: String, from: Day, lastSeen: Day, elsewhereUntil: Day? = nil) {
        self.countryCode = countryCode
        self.from = from
        self.lastSeen = lastSeen
        self.elsewhereUntil = elsewhereUntil
    }

    /// Adds one location check.
    ///
    /// Days without a check are counted when the area is the same before and after them,
    /// and are left out when it is different.
    /// - Returns: The new presence, and the stay that ended, if it was in a listed area.
    public static func recording(
        countryCode: String, on day: Day, after previous: Presence?, in list: AreaList
    ) -> (presence: Presence, finished: Trip?) {
        guard var presence = previous else {
            return (Presence(countryCode: countryCode, from: day, lastSeen: day), nil)
        }
        let oldArea = list.area(countryCode: presence.countryCode)
        let newArea = list.area(countryCode: countryCode)
        if presence.countryCode == countryCode || (oldArea != nil && oldArea?.id == newArea?.id) {
            presence.countryCode = countryCode
            presence.lastSeen = max(presence.lastSeen, day)
            return (presence, nil)
        }
        let finished = oldArea.map { Trip(areaID: $0.id, from: presence.from, to: presence.lastSeen) }
        let arrived = Presence(countryCode: countryCode, from: day, lastSeen: day, elsewhereUntil: presence.lastSeen)
        return (arrived, finished)
    }
}
