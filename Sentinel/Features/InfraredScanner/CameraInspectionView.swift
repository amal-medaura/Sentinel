@preconcurrency import AVFoundation
import Observation
import SwiftUI
import UIKit

enum CameraInspectionMode: Sendable { case infrared, lens }

@MainActor
@Observable
final class CameraInspectionModel: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated(unsafe) let session = AVCaptureSession()
    private nonisolated(unsafe) let sessionQueue = DispatchQueue(label: "org.sentinel.camera-session", qos: .userInitiated)
    private(set) var candidates: [CGRect] = []
    private(set) var isRunning = false
    private(set) var errorMessage: String?
    var sensitivity = 0.82
    var torchLevel: Float = 0.35

    func start(mode: CameraInspectionMode) async {
        guard await AVCaptureDevice.requestAccess(for: .video) else {
            errorMessage = "Camera permission is required for optical inspection."
            return
        }
        let torchLevel = torchLevel
        sessionQueue.async { [weak self] in
            self?.configureAndStart(mode: mode, torchLevel: torchLevel)
        }
    }

    nonisolated private func configureAndStart(mode: CameraInspectionMode, torchLevel: Float) {
        do {
            session.beginConfiguration()
            var configurationCommitted = false
            defer {
                if !configurationCommitted { session.commitConfiguration() }
            }
            session.sessionPreset = .high
            session.inputs.forEach(session.removeInput)
            session.outputs.forEach(session.removeOutput)
            let position: AVCaptureDevice.Position = mode == .infrared ? .back : .back
            guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position) else {
                throw SentinelError.hardwareUnavailable("Rear camera")
            }
            let input = try AVCaptureDeviceInput(device: camera)
            guard session.canAddInput(input) else {
                throw SentinelError.hardwareUnavailable("Camera input")
            }
            session.addInput(input)
            let output = AVCaptureVideoDataOutput()
            output.alwaysDiscardsLateVideoFrames = true
            output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            output.setSampleBufferDelegate(self, queue: sessionQueue)
            guard session.canAddOutput(output) else {
                throw SentinelError.hardwareUnavailable("Camera analysis")
            }
            session.addOutput(output)
            session.commitConfiguration()
            configurationCommitted = true
            if mode == .lens, camera.hasTorch {
                try camera.lockForConfiguration()
                try camera.setTorchModeOn(level: min(torchLevel, 0.7))
                camera.unlockForConfiguration()
            }
            session.startRunning()
            Task { @MainActor [weak self] in self?.isRunning = true }
        } catch {
            let message = error.localizedDescription
            Task { @MainActor [weak self] in self?.errorMessage = message }
        }
    }

    func stop() {
        sessionQueue.async { [weak self] in
            guard let self else { return }
            for case let input as AVCaptureDeviceInput in self.session.inputs where input.device.hasTorch {
                try? input.device.lockForConfiguration()
                input.device.torchMode = .off
                input.device.unlockForConfiguration()
            }
            self.session.stopRunning()
        }
        isRunning = false
        candidates = []
    }

    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let boxes = Self.detectBrightRegions(buffer, threshold: 0.82)
        Task { @MainActor [weak self] in
            guard let self else { return }
            // A candidate must remain present across updates; interpolation suppresses one-frame noise.
            self.candidates = boxes.filter { candidate in
                self.candidates.isEmpty || self.candidates.contains { $0.intersects(candidate.insetBy(dx: -0.08, dy: -0.08)) }
            }
            if self.candidates.isEmpty { self.candidates = boxes }
        }
    }

    nonisolated private static func detectBrightRegions(_ pixelBuffer: CVPixelBuffer, threshold: Double) -> [CGRect] {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixelBuffer) else { return [] }
        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let pointer = base.assumingMemoryBound(to: UInt8.self)
        let columns = 12
        let rows = 18
        var boxes: [CGRect] = []
        for row in 0..<rows {
            for column in 0..<columns {
                var bright = 0
                var sampled = 0
                let minX = column * width / columns
                let maxX = (column + 1) * width / columns
                let minY = row * height / rows
                let maxY = (row + 1) * height / rows
                for y in stride(from: minY, to: maxY, by: 8) {
                    for x in stride(from: minX, to: maxX, by: 8) {
                        let offset = y * bytesPerRow + x * 4
                        let luminance = (Double(pointer[offset]) + Double(pointer[offset + 1]) + Double(pointer[offset + 2])) / 765
                        if luminance >= threshold { bright += 1 }
                        sampled += 1
                    }
                }
                if sampled > 0, Double(bright) / Double(sampled) > 0.18 {
                    boxes.append(CGRect(
                        x: CGFloat(column) / CGFloat(columns),
                        y: CGFloat(row) / CGFloat(rows),
                        width: 1 / CGFloat(columns),
                        height: 1 / CGFloat(rows)
                    ))
                }
            }
        }
        return Array(boxes.prefix(20))
    }
}

struct CameraScannerUnavailableView: View {
    let mode: CameraInspectionMode
    @State private var model = CameraInspectionModel()

    var body: some View {
        ZStack {
            CameraPreview(session: model.session).ignoresSafeArea(edges: .bottom)
            GeometryReader { proxy in
                ForEach(Array(model.candidates.enumerated()), id: \.offset) { _, box in
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(SentinelColor.warning, lineWidth: 3)
                        .frame(width: box.width * proxy.size.width, height: box.height * proxy.size.height)
                        .position(x: box.midX * proxy.size.width, y: box.midY * proxy.size.height)
                        .accessibilityLabel("Possible bright optical anomaly")
                }
            }
            VStack {
                Spacer()
                Text(guidance)
                    .font(.footnote)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                    .padding()
            }
        }
        .navigationTitle(mode == .infrared ? "Light Anomaly Inspection" : "Lens Reflection")
        .navigationBarTitleDisplayMode(.inline)
        .task { await model.start(mode: mode) }
        .onReceive(NotificationCenter.default.publisher(for: .sentinelEmergencyExit)) { _ in model.stop() }
        .onDisappear(perform: model.stop)
    }

    private var guidance: String {
        switch mode {
        case .infrared:
            "Highlights bright camera-visible regions, not verified infrared. Sensitivity varies by iPhone camera; reflections and ordinary lights cause false positives, and many cameras emit no infrared."
        case .lens:
            "Move slowly and inspect reflections from several angles. Glass, mirrors, jewelry, polished metal, and plastic commonly reflect the torch."
        }
    }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer?.session = session
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.previewLayer?.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer? { layer as? AVCaptureVideoPreviewLayer }
        override init(frame: CGRect) {
            super.init(frame: frame)
            previewLayer?.videoGravity = .resizeAspectFill
        }
        required init?(coder: NSCoder) { nil }
    }
}
