import SwiftUI
import UIKit

struct DeviceView: View {
    @EnvironmentObject private var bluetooth: BluetoothService

    var body: some View {
        List {
            Section {
                ScreenHeader(title: "Device", subtitle: "Bluetooth")
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
            }
            Section("Your band") {
                infoRow("Name", BluetoothService.targetName)
                infoRow("Model", BluetoothService.targetModel)
                infoRow("Firmware", BluetoothService.targetFirmware)
                infoRow("Status", bluetooth.connectedName.map { "Connected · \($0)" } ?? "Not connected")
                if bluetooth.isConnected {
                    Button("Disconnect", role: .destructive) { bluetooth.disconnect() }
                }
            }
            .listRowBackground(Color.surface)
            scanSection
                .listRowBackground(Color.surface)
            BorelLegalLinks()
                .listRowBackground(Color.surface)
        }
        .scrollContentBackground(.hidden)
        .background(Color.page.ignoresSafeArea())
    }

    private var scanSection: some View {
        Section {
            if let notice {
                VStack(alignment: .leading, spacing: 8) {
                    Text(notice).font(.subheadline).foregroundStyle(Color.scopeAmber)
                    if bluetooth.status == .unauthorized {
                        Button("Open Settings") {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        }
                    }
                }
            }
            if let error = bluetooth.errorMessage {
                Text(error).font(.subheadline).foregroundStyle(Color.scopeAmber)
            }
            Button {
                bluetooth.isScanning ? bluetooth.stopScan() : bluetooth.startScan()
            } label: {
                HStack {
                    Text(bluetooth.isScanning ? "STOP SCAN" : "SCAN FOR BANDS")
                        .font(.subheadline.monospaced().weight(.bold))
                    Spacer()
                    if bluetooth.isScanning { ProgressView().tint(Color.scopeTeal) }
                }
            }
            .foregroundStyle(Color.scopeTeal)
            ForEach(bluetooth.discovered) { band in
                bandRow(band)
            }
        } header: {
            Text("Nearby")
        } footer: {
            Text("Keep the band close and awake. \"\(BluetoothService.targetName)\" is listed first when found.")
        }
    }

    private var notice: String? {
        switch bluetooth.status {
        case .poweredOff: return "Bluetooth is off. Turn it on in Control Center to find your band."
        case .unauthorized: return "WhoopX isn't allowed to use Bluetooth. Turn it on in Settings."
        case .unsupported: return "This device doesn't support Bluetooth Low Energy."
        default: return nil
        }
    }

    private func bandRow(_ band: DiscoveredBand) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(band.name)
                    .font(.body.monospaced().weight(band.isTarget ? .bold : .regular))
                    .foregroundStyle(band.isTarget ? Color.scopeTeal : Color.ink)
                Text("\(band.rssi) dBm").font(.caption.monospaced()).foregroundStyle(Color.inkDim)
            }
            Spacer()
            if bluetooth.connectingID == band.id {
                ProgressView()
            } else {
                Button("Connect") { bluetooth.connect(band) }
                    .buttonStyle(.bordered)
                    .tint(Color.scopeTeal)
                    .disabled(bluetooth.isConnected)
            }
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).foregroundStyle(Color.inkDim)
            Spacer()
            Text(value)
                .font(.subheadline.monospaced())
                .foregroundStyle(Color.ink)
                .multilineTextAlignment(.trailing)
        }
    }
}

#Preview {
    DeviceView()
        .environmentObject(BluetoothService())
        .preferredColorScheme(.dark)
}
