import SwiftUI

@main
struct CarrierSwitchApp: App {
    @StateObject private var model = CarrierSwitchModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
        }
    }
}
