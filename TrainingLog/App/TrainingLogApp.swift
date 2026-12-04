import SwiftUI

@main
struct TrainingLogApp: App {
    @State private var services = AppServices.live()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.services, services)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { services.restTimer.restoreIfNeeded() }
                }
        }
    }
}
