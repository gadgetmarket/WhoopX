
import CoreBluetooth
import Combine
import Foundation

@MainActor
final class BluetoothService: NSObject, ObservableObject {

    static let targetName = "whoops"
    static let targetModel = "601_H20_00_S4_N1_V01"
    static let targetFirmware = "1.00.34"

    enum Status: Equatable {
        case idle
        case ready
        case poweredOff
        case unauthorized
        case unsupported
    }

    @Published var status: Status = .idle
    @Published var isScanning = false
    @Published var discovered: [DiscoveredBand] = []
    @Published var connectedName: String?
    @Published var connectingID: UUID?
    @Published var heartRate: Int?
    @Published var heartHistory: [Int] = []
    @Published var battery: Int?
    @Published var errorMessage: String?

    private var central: CBCentralManager?
    private var peripherals: [UUID: CBPeripheral] = [:]
    private var connected: CBPeripheral?
    private var wantsScan = false

    private let hrService = CBUUID(string: "180D")
    private let hrMeasurement = CBUUID(string: "2A37")
    private let batteryService = CBUUID(string: "180F")
    private let batteryLevel = CBUUID(string: "2A19")

    private let restorationID = "one.borel.whoopx.bluetooth"

    var isConnected: Bool {
        connectedName != nil
    }

    override init() {
        super.init()
        createCentralManager()
    }

    private func createCentralManager() {
        central = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [
                CBCentralManagerOptionRestoreIdentifierKey: restorationID
            ]
        )
    }

    func startScan() {
        wantsScan = true
        errorMessage = nil

        discovered.removeAll()

        if central == nil {
            createCentralManager()
        } else {
            beginScanIfReady()
        }
    }

    func stopScan() {
        wantsScan = false
        central?.stopScan()
        isScanning = false
    }

    func connect(_ band: DiscoveredBand) {
        guard
            let central,
            central.state == .poweredOn,
            let peripheral = peripherals[band.id]
        else {
            errorMessage = "Bluetooth is not ready to connect."
            return
        }

        stopScan()
        connectingID = band.id
        errorMessage = nil

        central.connect(peripheral)
    }

    func disconnect() {
        guard let connected else { return }
        central?.cancelPeripheralConnection(connected)
    }

    private func beginScanIfReady() {
        guard
            let central,
            central.state == .poweredOn,
            wantsScan
        else {
            return
        }

        guard !central.isScanning else {
            isScanning = true
            return
        }

        central.scanForPeripherals(
            withServices: nil,
            options: [
                CBCentralManagerScanOptionAllowDuplicatesKey: true
            ]
        )

        isScanning = true
    }

    private func resetReadings() {
        connected = nil
        connectedName = nil
        connectingID = nil
        heartRate = nil
        heartHistory = []
        battery = nil
    }

    private func handleState(_ state: CBManagerState) {
        switch state {
        case .poweredOn:
            status = .ready
            beginScanIfReady()

        case .poweredOff:
            status = .poweredOff
            isScanning = false
            resetReadings()

        case .unauthorized:
            status = .unauthorized
            isScanning = false

        case .unsupported:
            status = .unsupported
            isScanning = false

        default:
            status = .idle
        }
    }

    private func handleDiscovery(
        _ peripheral: CBPeripheral,
        name: String?,
        rssi: Int
    ) {
        let resolvedName: String

        if let name,
           !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            resolvedName = name.trimmingCharacters(
                in: .whitespacesAndNewlines
            )
        } else {
            resolvedName = "Unnamed device"
        }

        peripherals[peripheral.identifier] = peripheral

        let band = DiscoveredBand(
            id: peripheral.identifier,
            name: resolvedName,
            rssi: rssi
        )

        if let index = discovered.firstIndex(where: {
            $0.id == band.id
        }) {
            discovered[index] = band
        } else {
            discovered.append(band)
        }

        discovered.sort {
            ($0.isTarget ? 1 : 0, $0.rssi) >
            ($1.isTarget ? 1 : 0, $1.rssi)
        }
    }

    private func handleConnect(_ peripheral: CBPeripheral) {
        connected = peripheral
        connectingID = nil
        connectedName = peripheral.name ?? "Band"

        peripheral.delegate = self
        peripheral.discoverServices([
            hrService,
            batteryService
        ])
    }

    private func handleValue(_ characteristic: CBCharacteristic) {
        guard
            let data = characteristic.value,
            !data.isEmpty
        else {
            return
        }

        let bytes = [UInt8](data)

        if characteristic.uuid == hrMeasurement {
            let sixteenBit = bytes[0] & 0x01 != 0
            var bpm: Int?

            if sixteenBit, bytes.count >= 3 {
                bpm = Int(bytes[1]) | (Int(bytes[2]) << 8)
            } else if bytes.count >= 2 {
                bpm = Int(bytes[1])
            }

            if let bpm, bpm > 0 {
                heartRate = bpm
                heartHistory.append(bpm)

                if heartHistory.count > 120 {
                    heartHistory.removeFirst(
                        heartHistory.count - 120
                    )
                }
            }

        } else if characteristic.uuid == batteryLevel {
            battery = Int(bytes[0])
        }
    }
}

// MARK: - Core Bluetooth Delegates

extension BluetoothService: CBCentralManagerDelegate, CBPeripheralDelegate {

    nonisolated func centralManagerDidUpdateState(
        _ central: CBCentralManager
    ) {
        let state = central.state

        MainActor.assumeIsolated {
            handleState(state)
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        willRestoreState dict: [String: Any]
    ) {
        let restoredPeripherals =
            dict[CBCentralManagerRestoredStatePeripheralsKey]
            as? [CBPeripheral] ?? []

        let scanWasRestored =
            central.isScanning ||
            dict[CBCentralManagerRestoredStateScanServicesKey] != nil ||
            dict[CBCentralManagerRestoredStateScanOptionsKey] != nil

        MainActor.assumeIsolated {
            wantsScan = scanWasRestored
            isScanning = scanWasRestored

            for peripheral in restoredPeripherals {
                peripherals[peripheral.identifier] = peripheral
                peripheral.delegate = self

                switch peripheral.state {
                case .connected:
                    connected = peripheral
                    connectedName = peripheral.name ?? "Band"
                    connectingID = nil

                    if peripheral.services == nil {
                        peripheral.discoverServices([
                            hrService,
                            batteryService
                        ])
                    }

                case .connecting:
                    connectingID = peripheral.identifier

                default:
                    break
                }
            }
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let name =
            peripheral.name ??
            advertisementData[CBAdvertisementDataLocalNameKey] as? String

        let rssi = RSSI.intValue

        MainActor.assumeIsolated {
            handleDiscovery(
                peripheral,
                name: name,
                rssi: rssi
            )
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didConnect peripheral: CBPeripheral
    ) {
        MainActor.assumeIsolated {
            handleConnect(peripheral)
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: Error?
    ) {
        let message =
            error?.localizedDescription ??
            "Couldn't connect to the band."

        MainActor.assumeIsolated {
            resetReadings()
            errorMessage = message
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: Error?
    ) {
        MainActor.assumeIsolated {
            resetReadings()

            if let error {
                errorMessage = error.localizedDescription
            }

            beginScanIfReady()
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverServices error: Error?
    ) {
        guard error == nil else { return }

        let ids = [
            CBUUID(string: "2A37"),
            CBUUID(string: "2A19")
        ]

        for service in peripheral.services ?? [] {
            peripheral.discoverCharacteristics(
                ids,
                for: service
            )
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: Error?
    ) {
        guard error == nil else { return }

        for characteristic in service.characteristics ?? [] {
            if characteristic.properties.contains(.notify) {
                peripheral.setNotifyValue(
                    true,
                    for: characteristic
                )
            }

            if characteristic.properties.contains(.read) {
                peripheral.readValue(for: characteristic)
            }
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: Error?
    ) {
        guard error == nil else { return }

        MainActor.assumeIsolated {
            handleValue(characteristic)
        }
    }
}

