import Foundation
import VisaDaysCore

/// Everything the app remembers. It stays on the phone.
struct AppData: Codable {
    /// Ids of the areas on the Countries screen, in the order they were added.
    var tracked: [String] = []
    var past: [Trip] = []
    var trips: [Trip] = []
    var presence: Presence?
    /// Locations whose country is not known yet, for example because there was no internet.
    var pendingFixes: [LocationFix] = []
    var lastFixDate: Date?
    var plannedReminders: [String: Date] = [:]
}

struct LocationFix: Codable {
    let latitude: Double
    let longitude: Double
    let date: Date
}

/// Saves `AppData` as a file on the phone.
struct AppDataFile {
    private let url = URL.applicationSupportDirectory.appending(path: "visa-days.json")

    /// Throws when the file exists but cannot be opened yet, which happens
    /// when iOS starts the app before the phone is unlocked after a restart.
    func load() throws -> AppData {
        guard FileManager.default.fileExists(atPath: url.path) else { return AppData() }
        let contents = try Data(contentsOf: url)
        do {
            return try JSONDecoder().decode(AppData.self, from: contents)
        } catch {
            // Keeps a damaged file aside, so that nothing the user entered is overwritten.
            let copy = url.deletingPathExtension().appendingPathExtension("damaged.json")
            try? FileManager.default.removeItem(at: copy)
            try FileManager.default.moveItem(at: url, to: copy)
            return AppData()
        }
    }

    func save(_ data: AppData) throws {
        try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        // Readable in the background once the phone has been unlocked after a restart.
        try JSONEncoder().encode(data).write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
