import SwiftUI

@main
@MainActor
struct WylingoApp: App {
    init() {
        F.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .ignoresSafeArea()
                .preferredColorScheme(.light)
        }
    }
}
