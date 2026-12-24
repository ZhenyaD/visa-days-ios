import CoreLocation
import SwiftUI
import UIKit

struct LocationTestView: View {
    @ObservedObject var test: LocationTest
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("Location access", value: accessName)
                    switch test.status {
                    case .notDetermined:
                        Button("Allow location") { test.requestAccess() }
                    case .authorizedWhenInUse:
                        Button("Allow always") { test.requestAccess() }
                        Button("Open iPhone Settings") { openSettings() }
                    case .authorizedAlways:
                        Button("Check now") { test.checkNow() }
                    default:
                        Button("Open iPhone Settings") { openSettings() }
                    }
                } footer: {
                    Text("The test needs \"Always\". Close the app with the Home gesture and do not swipe it away in the app switcher.")
                }

                Section("Checks") {
                    if test.checks.isEmpty {
                        Text("No checks yet").foregroundStyle(.secondary)
                    }
                    ForEach(test.checks) { check in
                        VStack(alignment: .leading) {
                            Text(countryName(check.countryCode))
                            Text("\(check.date.formatted(date: .abbreviated, time: .shortened)), \(check.inBackground ? "in the background" : "app open")")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                if !test.checks.isEmpty {
                    Button("Clear checks", role: .destructive) { test.clear() }
                }
            }
            .navigationTitle("Visa Days")
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { test.checkNow() }
        }
    }

    private var accessName: String {
        switch test.status {
        case .notDetermined: "Not asked yet"
        case .authorizedAlways: "Always"
        case .authorizedWhenInUse: "While using the app"
        default: "Off"
        }
    }

    private func countryName(_ code: String?) -> String {
        guard let code else { return "Country not found" }
        return Locale.current.localizedString(forRegionCode: code) ?? code
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
    }
}
