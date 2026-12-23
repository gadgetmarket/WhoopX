
import SwiftData
import SwiftUI

struct RootView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem {
                    Label("Today", systemImage: "house.fill")
                }

            SleepView()
                .tabItem {
                    Label("Sleep", systemImage: "moon.fill")
                }

            WorkoutsView()
                .tabItem {
                    Label("Strain", systemImage: "figure.run")
                }

            TrendsView()
                .tabItem {
                    Label("Trends", systemImage: "chart.xyaxis.line")
                }

            DeviceView()
                .tabItem {
                    Label("Device", systemImage: "sensor")
                }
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
