import Observation
import SwiftUI

@MainActor
@Observable
final class NetworkScannerViewModel {
    enum State: Equatable { case idle, scanning, completed, failed(String) }

    private let discovery: any NetworkDiscovering
    private let classifier: any DeviceClassifying
    private let deduplicator = DeviceDeduplicator()
    private var scanTask: Task<Void, Never>?

    var state: State = .idle
    var devices: [NetworkDevice] = []
    var notices: [String] = []

    init(container: AppContainer) {
        discovery = container.networkDiscovery
        classifier = container.deviceClassifier
    }

    func start() {
        guard state != .scanning else { return }
        devices = []
        notices = []
        state = .scanning
        scanTask = Task {
            await deduplicator.reset()
            do {
                for try await event in discovery.scan(duration: .seconds(15)) {
                    try Task.checkCancellation()
                    switch event {
                    case .state(let message): notices = [message]
                    case .warning(let message):
                        if !notices.contains(message) { notices.append(message) }
                    case .device(var device):
                        device.classification = await classifier.classify(device)
                        let merged = await deduplicator.merge(device)
                        if let index = devices.firstIndex(where: { $0.id == merged.id }) {
                            devices[index] = merged
                        } else {
                            devices.append(merged)
                        }
                        devices.sort { ($0.hostName ?? "") < ($1.hostName ?? "") }
                    }
                }
                if !Task.isCancelled { state = .completed }
            } catch is CancellationError {
                state = .idle
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }

    func cancel() {
        scanTask?.cancel()
        scanTask = nil
        Task { await discovery.cancel() }
        state = .idle
    }
}

struct NetworkScannerView: View {
    @State private var viewModel: NetworkScannerViewModel

    init(container: AppContainer) {
        _viewModel = State(initialValue: NetworkScannerViewModel(container: container))
    }

    var body: some View {
        List {
            Section {
                Text("Discovers services devices choose to advertise. Guest-network isolation and silent devices can make results incomplete.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if !viewModel.notices.isEmpty {
                Section("Status") {
                    ForEach(viewModel.notices, id: \.self) { Text($0).font(.caption) }
                }
            }
            Section("Observed devices (\(viewModel.devices.count))") {
                if viewModel.devices.isEmpty {
                    ContentUnavailableView(
                        viewModel.state == .scanning ? "Listening for advertisements" : "No devices observed",
                        systemImage: "network.slash",
                        description: Text("This does not mean the network has no other devices.")
                    )
                }
                ForEach(viewModel.devices) { device in
                    DeviceRow(device: device)
                }
            }
        }
        .navigationTitle("Network Scanner")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                if viewModel.state == .scanning {
                    Button("Stop", role: .destructive, action: viewModel.cancel)
                } else {
                    Button("Scan", action: viewModel.start)
                }
            }
        }
        .overlay(alignment: .bottom) {
            if viewModel.state == .scanning {
                ProgressView().padding().background(.regularMaterial, in: Capsule())
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .sentinelEmergencyExit)) { _ in viewModel.cancel() }
        .onDisappear(perform: viewModel.cancel)
    }
}

struct DeviceRow: View {
    let device: NetworkDevice

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(device.classification.category == .potentialCamera ? SentinelColor.warning : SentinelColor.cyan)
                .frame(width: 32)
            VStack(alignment: .leading) {
                Text(device.hostName ?? "Unnamed advertised service").font(.headline)
                Text(device.classification.category.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text("\(device.advertisedServices.sorted().joined(separator: ", ")) • \(device.classification.confidence.rawValue) confidence")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        switch device.classification.category {
        case .potentialCamera, .networkVideoRecorder: "video"
        case .printer: "printer"
        case .router, .accessPoint: "wifi.router"
        case .smartTelevision: "tv"
        default: "network"
        }
    }
}
