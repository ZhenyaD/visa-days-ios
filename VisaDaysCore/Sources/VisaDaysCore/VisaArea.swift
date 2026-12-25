import Foundation

/// A country, or several countries that share one allowance, such as Schengen.
public struct VisaArea: Codable, Identifiable, Hashable, Sendable {
    public enum RuleType: String, Codable, Sendable {
        case rollingWindow = "rolling_window"
        case perEntry = "per_entry"
    }

    public let id: String
    public let name: String
    public let countryCodes: [String]
    public let ruleType: RuleType
    public let daysAllowed: Int
    public let windowDays: Int?
    /// Something specific that the rule does not say. Short enough for one row.
    public let condition: String?
    public let sourceUrl: URL
    public let lastChecked: Day

    public init(
        id: String, name: String, countryCodes: [String], ruleType: RuleType, daysAllowed: Int,
        windowDays: Int?, condition: String?, sourceUrl: URL, lastChecked: Day
    ) {
        self.id = id
        self.name = name
        self.countryCodes = countryCodes
        self.ruleType = ruleType
        self.daysAllowed = daysAllowed
        self.windowDays = windowDays
        self.condition = condition
        self.sourceUrl = sourceUrl
        self.lastChecked = lastChecked
    }

    /// The length of the period, or nil when days are counted per entry.
    var window: Int? {
        ruleType == .rollingWindow ? windowDays : nil
    }

    var isValid: Bool {
        guard !id.isEmpty, !countryCodes.isEmpty, daysAllowed > 0 else { return false }
        switch ruleType {
        case .perEntry: return true
        case .rollingWindow: return (windowDays ?? 0) > daysAllowed
        }
    }
}

/// The contents of `data/visa-free-areas.json`.
public struct AreaList: Codable, Sendable {
    public static let supportedSchema = 1

    public enum Problem: Error {
        case unsupportedSchema, invalidAreas
    }

    public let schemaVersion: Int
    public let lastUpdated: Day
    public let areas: [VisaArea]

    /// Reads the list and rejects one that the app could not count with.
    public init(json: Data) throws {
        self = try JSONDecoder().decode(AreaList.self, from: json)
        guard schemaVersion == Self.supportedSchema else { throw Problem.unsupportedSchema }
        guard !areas.isEmpty, areas.allSatisfy(\.isValid), Set(areas.map(\.id)).count == areas.count else {
            throw Problem.invalidAreas
        }
    }

    public func area(id: String) -> VisaArea? {
        areas.first { $0.id == id }
    }

    public func area(countryCode: String) -> VisaArea? {
        areas.first { $0.countryCodes.contains(countryCode) }
    }
}
