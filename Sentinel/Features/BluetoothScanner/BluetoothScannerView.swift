@preconcurrency import CoreBluetooth
import CryptoKit
import Observation
import SwiftUI

@MainActor
@Observable
final class BluetoothScannerModel: NSObject, CBCentralManagerDelegate {
    private var central: CBCentralManager!
    private var observed: [UUID: BluetoothDevice] = [:]
    private(set) var devices: [BluetoothDevice] = []
    private(set) var stateDescription = "Not started"
    private(set) var isScanning = false

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
    }

    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        let state = central.state
        let description: String
        switch state {
        case .poweredOn: description = "Bluetooth ready"
        case .poweredOff: description = "Bluetooth is off"
        case .unauthorized: description = "Bluetooth permission denied"
        case .unsupported: description = "Bluetooth LE unavailable"
        case .resetting: description = "Bluetooth resetting"
        case .unknown: description = "Bluetooth state unknown"
        @unknown default: description = "Bluetooth unavailable"
        }
        Task { @MainActor [weak self] in
            self?.stateDescription = description
            if state != .poweredOn { self?.isScanning = false }
        }
    }

    func start() {
        guard central.state == .poweredOn else { return }
        observed.removeAll(keepingCapacity: true)
        devices = []
        isScanning = true
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    func stop() {
        central.stopScan()
        isScanning = false
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let id = peripheral.identifier
        let rssi = RSSI.intValue
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name
        let services = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID] ?? []).map(\.uuidString)
        let manufacturerDigest = (advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data).map {
            SHA256.hash(data: $0).prefix(6).map { String(format: "%02x", $0) }.joined()
        }
        Task { @MainActor [weak self] in
            self?.consume(id: id, name: name, services: services, manufacturerDigest: manufacturerDigest, rssi: rssi)
        }
    }

    private func consume(id: UUID, name: String?, services: [String], manufacturerDigest: String?, rssi: Int) {
        var device = observed[id] ?? BluetoothDevice(
            id: id,
            name: name,
            serviceUUIDs: services,
            manufacturerDataDigest: manufacturerDigest,
            latestRSSI: rssi,
            signalHistory: [],
            firstSeen: .now,
            lastSeen: .now,
            isWatched: false
        )
        device.latestRSSI = rssi
        device.lastSeen = .now
        device.serviceUUIDs = Array(Set(device.serviceUUIDs + services)).sorted()
        device.signalHistory.append(rssi)
        if device.signalHistory.count > 60 { device.signalHistory.removeFirst() }
        observed[id] = device
        devices = observed.values.sorted { $0.latestRSSI > $1.latestRSSI }
    }
}

struct BluetoothScannerView: View {
    @State private var model = BluetoothScannerModel()

    var body: some View {
        List {
            Section {
                Text(model.stateDescription)
                Text("RSSI indicates relative signal strength, not precise distance. Silent, classic Bluetooth, and non-advertising devices may not appear.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Visible BLE advertisements (\(model.devices.count))") {
                if model.devices.isEmpty {
                    ContentUnavailableView("No advertisements observed", systemImage: "bluetooth.slash")
                }
                ForEach(model.devices) { device in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(device.name ?? "Unnamed BLE device").font(.headline)
                        Text("\(device.latestRSSI) dBm • \(signalLabel(device.latestRSSI))")
                            .font(.caption).foregroundStyle(.secondary)
                        if !device.serviceUUIDs.isEmpty {
                            Text(device.serviceUUIDs.joined(separator: ", ")).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .navigationTitle("Bluetooth Scanner")
        .toolbar {
            Button(model.isScanning ? "Stop" : "Scan") {
                model.isScanning ? model.stop() : model.start()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .sentinelEmergencyExit)) { _ in model.stop() }
        .onDisappear(perform: model.stop)
    }

    private func signalLabel(_ rssi: Int) -> String {
        if rssi >= -55 { return "strong relative signal" }
        if rssi >= -75 { return "moderate relative signal" }
        return "weak relative signal"
    }
}
