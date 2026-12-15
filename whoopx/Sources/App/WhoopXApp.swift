import SwiftData
import SwiftUI

@main
struct WhoopXApp: App {
    @StateObject private var bluetooth = BluetoothService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(bluetooth)
        }
        .modelContainer(for: Workout.self)
    }
}
