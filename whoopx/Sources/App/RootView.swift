import SwiftData
import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Today", systemImage: "waveform.path.ecg") }
            WorkoutsView()
                .tabItem { Label("Workouts", systemImage: "figure.run") }
            TrendsView()
                .tabItem { Label("Trends", systemImage: "chart.bar.xaxis") }
            DeviceView()
                .tabItem { Label("Device", systemImage: "dot.radiowaves.left.and.right") }
        }
        .tint(Color.scopeTeal)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    RootView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
}
