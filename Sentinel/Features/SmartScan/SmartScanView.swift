import Observation
import SwiftUI

@MainActor
@Observable
final class SmartScanCoordinator {
    enum Stage: String, CaseIterable, Identifiable {
        case readiness = "Readiness checks"
        case network = "Local network discovery"
        case bluetooth = "Bluetooth inspection"
        case infrared = "Light anomaly inspection"
        case optical = "Lens reflection inspection"
        case magnetic = "Magnetic baseline"
        case physical = "Physical room inspection"
        case assessment = "Assessment"
        var id: Self { self }
    }

    enum StageStatus: Equatable { case pending, active, completed, skipped(String), failed(String) }

    private let container: AppContainer
    private var task: Task<Void, Never>?
    var status = Dictionary(uniqueKeysWithValues: Stage.allCases.map { ($0, StageStatus.pending) })
    var discoveredDevices: [NetworkDevice] = []
    var isRunning = false

    init(container: AppContainer) { self.container = container }

    func start(completion: @escaping @MainActor (PrivacyAssessment) -> Void) {
        guard !isRunning else { return }
        status = Dictionary(uniqueKeysWithValues: Stage.allCases.map { ($0, StageStatus.pending) })
        isRunning = true
        task = Task {
            status[.readiness] = .active
            status[.readiness] = .completed
            status[.network] = .active
            do {
                for try await event in container.networkDiscovery.scan(duration: .seconds(8)) {
                    try Task.checkCancellation()
                    if case .device(var device) = event {
                        device.classification = await container.deviceClassifier.classify(device)
                        if !discoveredDevices.contains(where: { $0.id == device.id }) { discoveredDevices.append(device) }
                    }
                }
                status[.network] = .completed
            } catch is CancellationError {
                await cancel()
                return
            } catch {
                status[.network] = .failed(error.localizedDescription)
            }

            for stage in [Stage.bluetooth, .infrared, .optical, .magnetic, .physical] {
                status[stage] = .skipped("Open this guided tool to complete it; hardware resources are not run simultaneously.")
            }
            status[.assessment] = .active
            let completed: Set<ScannerTool> = status[.network] == .completed ? [.network] : []
            let assessment = await container.riskAssessment.assess(findings: [], completedTools: completed)
            status[.assessment] = .completed
            isRunning = false
            completion(assessment)
        }
    }

    func cancel() async {
        task?.cancel()
        task = nil
        await container.networkDiscovery.cancel()
        for stage in Stage.allCases where status[stage] == .active {
            status[stage] = .skipped("Cancelled by user")
        }
        isRunning = false
    }
}

struct SmartScanView: View {
    let model: AppModel
    @State private var coordinator: SmartScanCoordinator

    init(model: AppModel) {
        self.model = model
        _coordinator = State(initialValue: SmartScanCoordinator(container: model.container))
    }

    var body: some View {
        List {
            Section {
                Text("Smart Scan coordinates compatible operations and leaves camera, microphone, and guided sensor stages under your control.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Stages") {
                ForEach(SmartScanCoordinator.Stage.allCases) { stage in
                    HStack {
                        Image(systemName: icon(for: coordinator.status[stage] ?? .pending))
                            .foregroundStyle(color(for: coordinator.status[stage] ?? .pending))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading) {
                            Text(stage.rawValue)
                            if case .skipped(let reason) = coordinator.status[stage] {
                                Text(reason).font(.caption).foregroundStyle(.secondary)
                            }
                            if case .failed(let reason) = coordinator.status[stage] {
                                Text(reason).font(.caption).foregroundStyle(SentinelColor.critical)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Section {
                Button(coordinator.isRunning ? "Cancel Scan" : "Start Scan", role: coordinator.isRunning ? .destructive : nil) {
                    if coordinator.isRunning {
                        Task { await coordinator.cancel() }
                    } else {
                        coordinator.start { model.assessment = $0 }
                    }
                }
            }
        }
        .navigationTitle("Smart Scan")
        .onReceive(NotificationCenter.default.publisher(for: .sentinelEmergencyExit)) { _ in
            Task { await coordinator.cancel() }
        }
        .onDisappear {
            if coordinator.isRunning { Task { await coordinator.cancel() } }
        }
    }

    private func icon(for status: SmartScanCoordinator.StageStatus) -> String {
        switch status {
        case .pending: "circle"
        case .active: "progress.indicator"
        case .completed: "checkmark.circle.fill"
        case .skipped: "forward.circle"
        case .failed: "exclamationmark.circle.fill"
        }
    }

    private func color(for status: SmartScanCoordinator.StageStatus) -> Color {
        switch status {
        case .completed: SentinelColor.accent
        case .failed: SentinelColor.critical
        case .active: SentinelColor.cyan
        default: .secondary
        }
    }
}
