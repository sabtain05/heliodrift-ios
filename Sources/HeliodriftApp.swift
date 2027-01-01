import SwiftUI

@main
struct HeliodriftApp: App {
    var body: some Scene {
        WindowGroup {
            FlightRootView()
                .statusBarHidden(true)
                .persistentSystemOverlays(.hidden)
                .preferredColorScheme(.dark)
        }
    }
}
