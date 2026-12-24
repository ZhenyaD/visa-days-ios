import SwiftUI
import VisaDaysCore

/// Colours from design/visa-days.html. The app is dark only.
enum Theme {
    static let background = Color(hex: 0x0B0B0C)
    static let card = Color(hex: 0x161618)
    static let line = Color(hex: 0x242427)
    static let fill = Color(hex: 0x2A2A2E)
    static let ink = Color(hex: 0xF5F5F3)
    static let mute = Color(hex: 0x96969C)
    static let green = Color(hex: 0x4FC78E)
    static let amber = Color(hex: 0xF3B23F)
    static let red = Color(hex: 0xFF6259)
    static let redFill = Color(hex: 0x3A1A1A)
    static let remove = Color(hex: 0xD4342C)

    static let tabBar = Color(hex: 0x1D1D20)
    /// The brightest gray, used for the Undo message.
    static let raised = Color(hex: 0x36363B)

    /// The dark tint of the bottom bar and the plus button.
    static let glass = Color(hex: 0x1F1F22)
    static let glassEdge = LinearGradient(
        colors: [.white.opacity(0.3), .white.opacity(0.07), .white.opacity(0.07), .white.opacity(0.22)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let selectedTab = Color(hex: 0x4A4A50).opacity(0.56)
    static let tabIcon = Color(hex: 0xA9A9AE)

    static let margin: CGFloat = 24

    /// Red up to 7 days left, amber up to 14, green above that.
    static func status(daysLeft: Int) -> Color {
        switch daysLeft {
        case ...7: red
        case ...14: amber
        default: green
        }
    }
}

extension Color {
    fileprivate init(hex: UInt32) {
        self.init(
            red: Double(hex >> 16 & 0xFF) / 255,
            green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

// MARK: Text

extension Int {
    /// "1 day", "12 days"
    var dayText: String { "\(self) \(self == 1 ? "day" : "days")" }
}

extension Day {
    static let monthNames = [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    /// "5 Mar"
    var shortText: String { "\(components.day) \(Self.monthNames[components.month - 1].prefix(3))" }

    /// "5 Mar 2027"
    var fullText: String { "\(shortText) \(components.year)" }
}

extension Trip {
    /// "4 Jan – 20 Jan 2027", or "26 Dec 2026 – 5 Jan 2027" when the years differ
    var datesText: String {
        let startYear = from.components.year, endYear = to.components.year
        let start = startYear == endYear ? from.shortText : "\(from.shortText) \(startYear)"
        // With large text the range may take two rows, but a date itself never breaks.
        return ["\(start) –", "\(to.shortText) \(endYear)"]
            .map { $0.replacingOccurrences(of: " ", with: "\u{A0}") }
            .joined(separator: " ")
    }
}

extension VisaArea {
    var ruleText: String {
        if ruleType == .rollingWindow, let windowDays { return "\(daysAllowed) in \(windowDays) days" }
        return "\(daysAllowed) per entry"
    }

    /// The country code whose flag stands for the area.
    var flagCode: String { countryCodes.count > 1 ? "EU" : countryCodes[0] }
}

enum CountryName {
    /// The app is in English, whatever the phone's language is.
    static func text(_ code: String) -> String {
        Locale(identifier: "en_US").localizedString(forRegionCode: code) ?? code
    }
}
