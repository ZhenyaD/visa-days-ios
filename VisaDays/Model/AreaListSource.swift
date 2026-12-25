import Foundation
import VisaDaysCore

/// The list of areas: the copy inside the app, replaced by a newer one from GitHub when there is one.
struct AreaListSource {
    private static let remote = URL(string: "https://raw.githubusercontent.com/ZhenyaD/visa-days-ios/main/data/visa-free-areas.json")!
    private static let lastCheckKey = "areaListLastCheck"
    private static let checkInterval: TimeInterval = 86_400

    private let saved = URL.applicationSupportDirectory.appending(path: "visa-free-areas.json")

    func load() -> AreaList {
        let bundled = Bundle.main.url(forResource: "visa-free-areas", withExtension: "json")!
        // The list inside the app is checked by the unit tests.
        let builtIn = try! AreaList(json: Data(contentsOf: bundled))
        guard let data = try? Data(contentsOf: saved), let downloaded = try? AreaList(json: data),
              downloaded.lastUpdated >= builtIn.lastUpdated else { return builtIn }
        return downloaded
    }

    /// Returns a newer list, or nil to keep the current one. Asks at most once a day.
    func update(from current: AreaList) async -> AreaList? {
        let defaults = UserDefaults.standard
        if let last = defaults.object(forKey: Self.lastCheckKey) as? Date,
           abs(last.timeIntervalSinceNow) < Self.checkInterval { return nil }
        guard let (data, response) = try? await URLSession.shared.data(from: Self.remote),
              (response as? HTTPURLResponse)?.statusCode == 200,
              let list = try? AreaList(json: data) else { return nil }
        defaults.set(Date(), forKey: Self.lastCheckKey)
        guard list.lastUpdated > current.lastUpdated else { return nil }
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try? data.write(to: saved, options: .atomic)
        return list
    }
}
