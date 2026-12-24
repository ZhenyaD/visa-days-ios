import SwiftUI
import UIKit

@main
struct VisaDaysApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        WindowGroup {
            LocationTestView(test: .shared)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // iOS can start the app in the background after a move. Monitoring must
        // be set up here, because no screen is shown in that case.
        LocationTest.shared.start()
        return true
    }
}
