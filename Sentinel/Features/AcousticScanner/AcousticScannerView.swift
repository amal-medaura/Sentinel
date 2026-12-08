@preconcurrency import AVFoundation
import Observation
import SwiftUI

@MainActor
@Observable
final class AcousticScannerModel {
    private let engine = AVAudioEngine()
    private(set) var isRunning = false
    private(set) var relativeLevel: Double = 0
    private(set) var spectrum = Array(repeating: 0.0, count: 24)
    private(set) var baseline: Double?
    private var baselineSamples: [Double] = []
    private var tapInstalled = false
    var errorMessage: String?

    func start() {
        guard !isRunning else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)
            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0 else { throw SentinelError.hardwareUnavailable("Microphone") }
            input.installTap(onBus: 0, bufferSize: 1_024, format: format) { [weak self] buffer, _ in
                guard let channel = buffer.floatChannelData?.pointee else { return }
                let count = min(Int(buffer.frameLength), 1_024)
                let samples = Array(UnsafeBufferPointer(start: channel, count: count))
                Task { @MainActor [weak self] in self?.consume(samples) }
            }
            tapInstalled = true
            engine.prepare()
            try engine.start()
            isRunning = true
        } catch {
            errorMessage = error.localizedDescription
            stop()
        }
    }

    func stop() {
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        engine.stop()
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isRunning = false
    }

    private func consume(_ samples: [Float]) {
        guard !samples.isEmpty else { return }
        let meanSquare = samples.reduce(0.0) { $0 + Double($1 * $1) } / Double(samples.count)
        let rms = sqrt(meanSquare)
        relativeLevel = 0.2 * rms + 0.8 * relativeLevel
        if baseline == nil {
            baselineSamples.append(relativeLevel)
            if baselineSamples.count >= 40 {
                baseline = baselineSamples.sorted()[baselineSamples.count / 2]
            }
        }

        let stride = max(samples.count / 256, 1)
        let downsampled = Swift.stride(from: 0, to: samples.count, by: stride).map { Double(samples[$0]) }
        spectrum = (1...24).map { bin in
            var real = 0.0
            var imaginary = 0.0
            for (index, sample) in downsampled.enumerated() {
                let angle = 2 * Double.pi * Double(bin * index) / Double(downsampled.count)
                real += sample * cos(angle)
                imaginary -= sample * sin(angle)
            }
            return min(1, sqrt(real * real + imaginary * imaginary) / Double(downsampled.count) * 20)
        }
    }
}

struct AcousticScannerView: View {
    @State private var model = AcousticScannerModel()
    @State private var permissionDenied = false

    var body: some View {
        VStack(spacing: 24) {
            Text(String(format: "%.3f", model.relativeLevel))
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text("Relative ambient level").font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(Array(model.spectrum.enumerated()), id: \.offset) { _, value in
                    Capsule()
                        .fill(SentinelColor.cyan)
                        .frame(maxWidth: .infinity)
                        .frame(height: max(3, value * 160))
                }
            }
            .frame(height: 160, alignment: .bottom)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Relative frequency visualization")
            .accessibilityValue("Current relative level \(model.relativeLevel)")
            if permissionDenied {
                Text("Microphone access is denied. Enable it in Settings to use optional acoustic analysis.")
                    .foregroundStyle(SentinelColor.warning)
            }
            Button(model.isRunning ? "Stop Analysis" : "Start Analysis") {
                model.isRunning ? model.stop() : requestAndStart()
            }
            .buttonStyle(.borderedProminent)
            Text("Analysis is local and raw audio is not stored. This tool cannot determine whether a hidden microphone is recording and cannot detect silent recording equipment.")
                .font(.footnote).foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .navigationTitle("Acoustic Analysis")
        .onReceive(NotificationCenter.default.publisher(for: .sentinelEmergencyExit)) { _ in model.stop() }
        .onDisappear(perform: model.stop)
    }

    private func requestAndStart() {
        Task {
            let granted = await AVCaptureDevice.requestAccess(for: .audio)
            permissionDenied = !granted
            if granted { model.start() }
        }
    }
}
