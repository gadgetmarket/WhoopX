
import SwiftUI
import UIKit

struct DeviceView: View {
    @EnvironmentObject private var bluetooth: BluetoothService

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                connectionCard
                bandDetails
                nearbySection
                BorelLegalLinks()
            }
            .padding(20)
        }
        .background(Color.page.ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("DEVICE")
                .font(.system(size: 26, weight: .black))
                .tracking(3)

            Text("Your WhoopX band and connection")
                .font(.subheadline)
                .foregroundStyle(Color.inkDim)
        }
    }

    private var connectionCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Image(systemName: "wave.3.right")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.scopeTeal)

                Spacer()

                Text(bluetooth.isConnected ? "CONNECTED" : "DISCONNECTED")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(
                        bluetooth.isConnected ? Color.scopeTeal : Color.inkDim
                    )
            }

            Text(bluetooth.isConnected ? "Your band is connected" : "Your band is not connected")
                .font(.system(size: 21, weight: .bold))

            Text(
                bluetooth.connectedName ??
                "Connect your band to start receiving available sensor data."
            )
            .font(.subheadline)
            .foregroundStyle(Color.inkDim)

            if bluetooth.isConnected {
                Button(role: .destructive) {
                    bluetooth.disconnect()
                } label: {
                    Label("Disconnect band", systemImage: "xmark.circle")
                        .font(.subheadline.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .buttonStyle(.bordered)
                .tint(Color.scopeAmber)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 22))
    }

    private var bandDetails: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("BAND INFORMATION")

            detailRow("Device name", BluetoothService.targetName)
            detailRow("Model", BluetoothService.targetModel)
            detailRow("Firmware", BluetoothService.targetFirmware)

            Divider().overlay(Color.white.opacity(0.08))

            detailRow(
                "Connection",
                bluetooth.connectedName ?? "Not connected"
            )
        }
        .padding(18)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var nearbySection: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("NEARBY DEVICES")

            if let notice {
                Text(notice)
                    .font(.subheadline)
                    .foregroundStyle(Color.scopeAmber)

                if bluetooth.status == .unauthorized {
                    Button("OPEN SETTINGS") {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.scopeTeal)
                }
            }

            if let error = bluetooth.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(Color.scopeAmber)
            }

            Button {
                bluetooth.isScanning ? bluetooth.stopScan() : bluetooth.startScan()
            } label: {
                HStack {
                    Image(systemName: bluetooth.isScanning ? "stop.fill" : "antenna.radiowaves.left.and.right")

                    Text(bluetooth.isScanning ? "STOP SCANNING" : "SCAN FOR BANDS")
                        .font(.subheadline.weight(.bold))

                    Spacer()

                    if bluetooth.isScanning {
                        ProgressView().tint(Color.scopeTeal)
                    }
                }
                .foregroundStyle(Color.scopeTeal)
                .padding(16)
                .background(Color.scopeTeal.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            if bluetooth.discovered.isEmpty && !bluetooth.isScanning {
                Text("No nearby devices found yet.")
                    .font(.caption)
                    .foregroundStyle(Color.inkDim)
                    .padding(.vertical, 6)
            }

            ForEach(bluetooth.discovered) { band in
                HStack(spacing: 12) {
                    Image(systemName: "wave.3.right")
                        .foregroundStyle(
                            band.isTarget ? Color.scopeTeal : Color.inkDim
                        )

                    VStack(alignment: .leading, spacing: 4) {
                        Text(band.name)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.ink)

                        Text("\(band.rssi) dBm")
                            .font(.caption.monospaced())
                            .foregroundStyle(Color.inkDim)
                    }

                    Spacer()

                    if bluetooth.connectingID == band.id {
                        ProgressView()
                    } else {
                        Button("Connect") {
                            bluetooth.connect(band)
                        }
                        .font(.caption.weight(.bold))
                        .tint(Color.scopeTeal)
                        .buttonStyle(.bordered)
                        .disabled(bluetooth.isConnected)
                    }
                }
                .padding(.vertical, 8)

                Divider().overlay(Color.white.opacity(0.06))
            }

            Text("Keep your band close and awake while scanning.")
                .font(.caption)
                .foregroundStyle(Color.inkDim)
        }
        .padding(18)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var notice: String? {
        switch bluetooth.status {
        case .poweredOff:
            return "Bluetooth is off. Turn it on to find your band."
        case .unauthorized:
            return "WhoopX needs Bluetooth permission."
        case .unsupported:
            return "Bluetooth Low Energy is not supported."
        default:
            return nil
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .bold))
            .tracking(2)
            .foregroundStyle(Color.inkDim)
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(Color.inkDim)

            Spacer()

            Text(value)
                .font(.caption.monospaced().weight(.semibold))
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
