import Foundation

struct DiscoveredBand: Identifiable, Hashable {
    let id: UUID
    var name: String
    var rssi: Int

    var isTarget: Bool { name.lowercased() == BluetoothService.targetName }
}
