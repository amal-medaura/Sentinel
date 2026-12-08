import CoreMotion
import Observation
import SwiftUI

@MainActor
@Observable
final class MagneticScannerModel {
    private let manager = CMMotionManager()
    private var calibrationSamples: [Double] = []
    private(set) var baseline: Double?
    private(set) var measurements: [SensorMeasurement] = []
    private(set) var peak: Double = 0
    var sensitivity: Double = 20
    var errorMessage: String?

    var isAvailable: Bool { manager.isMagnetometerAvailable }
    var isRunning: Bool { manager.isMagnetometerActive }
    var latest: SensorMeasurement? { measurements.last }
    var deviation: Double? {
        guard let baseline, let value = latest?.magnitude else { return nil }
        return abs(value - baseline)
    }

    func start() {
        guard isAvailable, !isRunning else {
            if !isAvailable { errorMessage = "This device has no available magnetometer." }
            return
        }
        calibrationSamples = []
        baseline = nil
        measurements = []
        peak = 0
        manager.magnetometerUpdateInterval = 0.1
        manager.startMagnetometerUpdates(to: .main) { [weak self] data, error in
            let errorMessage = error?.localizedDescription
            guard let field = data?.magneticField else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let errorMessage {
                    self.errorMessage = errorMessage
                    return
                }
            let magnitude = sqrt(field.x * field.x + field.y * field.y + field.z * field.z)
            let previous = self.measurements.last?.magnitude ?? magnitude
            let smoothed = (0.25 * magnitude) + (0.75 * previous)
            let reading = SensorMeasurement(id: UUID(), timestamp: .now, x: field.x, y: field.y, z: field.z, magnitude: smoothed)
            self.measurements.append(reading)
            if self.measurements.count > 300 { self.measurements.removeFirst(self.measurements.count - 300) }
            self.peak = max(self.peak, smoothed)
            if self.baseline == nil {
                self.calibrationSamples.append(smoothed)
                if self.calibrationSamples.count >= 40 {
                    let sorted = self.calibrationSamples.sorted()
                    self.baseline = sorted[sorted.count / 2]
                }
            }
            }
        }
    }

    func recalibrate() {
        calibrationSamples = []
        baseline = nil
    }

    func stop() { manager.stopMagnetometerUpdates() }
}

struct MagneticScannerView: View {
    @State private var model = MagneticScannerModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(model.latest.map { String(format: "%.1f μT", $0.magnitude) } ?? "— μT")
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(model.baseline.map { "Baseline \(String(format: "%.1f", $0)) μT • Peak \(String(format: "%.1f", model.peak)) μT" } ?? "Hold the phone still while the environmental baseline is measured.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                MagneticWaveform(values: model.measurements.map(\.magnitude), baseline: model.baseline)
                    .frame(height: 180)
                    .accessibilityLabel("Magnetic waveform")
                    .accessibilityValue(model.deviation.map { "Current baseline deviation \(String(format: "%.1f", $0)) microteslas" } ?? "Calibrating")
                if let deviation = model.deviation, deviation > model.sensitivity {
                    Label("Baseline-relative anomaly: \(String(format: "%.1f", deviation)) μT deviation", systemImage: "exclamationmark.triangle")
                        .foregroundStyle(SentinelColor.warning)
                }
                VStack(alignment: .leading) {
                    Text("Anomaly sensitivity: \(Int(model.sensitivity)) μT")
                    Slider(value: $model.sensitivity, in: 5...100, step: 5)
                }
                HStack {
                    Button(model.isRunning ? "Stop" : "Start") {
                        model.isRunning ? model.stop() : model.start()
                    }
                    .buttonStyle(.borderedProminent)
                    Button("Recalibrate", action: model.recalibrate).buttonStyle(.bordered)
                }
                Text("Magnets, speakers, chargers, wiring, and ordinary electronics can cause anomalies. The magnetometer is not an RF detector and cannot identify a hidden camera by itself.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("Magnetic Scanner")
        .onReceive(NotificationCenter.default.publisher(for: .sentinelEmergencyExit)) { _ in model.stop() }
        .onDisappear(perform: model.stop)
    }
}

private struct MagneticWaveform: View {
    let values: [Double]
    let baseline: Double?

    var body: some View {
        Canvas { context, size in
            guard values.count > 1, let minValue = values.min(), let maxValue = values.max() else { return }
            let range = max(maxValue - minValue, 1)
            var path = Path()
            for (index, value) in values.enumerated() {
                let point = CGPoint(
                    x: CGFloat(index) / CGFloat(values.count - 1) * size.width,
                    y: size.height - CGFloat((value - minValue) / range) * size.height
                )
                index == 0 ? path.move(to: point) : path.addLine(to: point)
            }
            context.stroke(path, with: .color(SentinelColor.accent), lineWidth: 2)
        }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
