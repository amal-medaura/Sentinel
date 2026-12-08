import SwiftUI

struct ScannerHubView: View {
    let model: AppModel

    var body: some View {
        List {
            Section {
                NavigationLink { SmartScanView(model: model) } label: {
                    ScannerCard(title: "Smart Scan", subtitle: "Guided multi-method inspection", symbol: "sparkles", available: true)
                }
                NavigationLink { NetworkScannerView(container: model.container) } label: {
                    ScannerCard(title: "Network Scanner", subtitle: "Bonjour and DNS-SD advertisements", symbol: "network", available: true)
                }
                NavigationLink { CameraScannerUnavailableView(mode: .infrared) } label: {
                    ScannerCard(title: "Infrared Inspection", subtitle: "Camera-visible light anomalies", symbol: "camera.filters", available: true)
                }
                NavigationLink { CameraScannerUnavailableView(mode: .lens) } label: {
                    ScannerCard(title: "Lens Reflection", subtitle: "Guided torch reflection inspection", symbol: "flashlight.on.fill", available: true)
                }
                NavigationLink { MagneticScannerView() } label: {
                    ScannerCard(title: "Magnetic Scanner", subtitle: "Baseline-relative field anomalies", symbol: "waveform.path", available: true)
                }
                NavigationLink { BluetoothScannerView() } label: {
                    ScannerCard(title: "Bluetooth Scanner", subtitle: "Visible BLE advertisements", symbol: "bluetooth", available: true)
                }
                NavigationLink { AcousticScannerView() } label: {
                    ScannerCard(title: "Acoustic Analysis", subtitle: "Local ambient spectrum analysis", symbol: "waveform", available: true)
                }
                NavigationLink { MissingModelView() } label: {
                    ScannerCard(title: "AI Object Inspection", subtitle: "Validated model not installed", symbol: "viewfinder.circle", available: false)
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Inspection Tools")
    }
}

private struct MissingModelView: View {
    var body: some View {
        ContentUnavailableView(
            "Validated Model Required",
            systemImage: "cpu",
            description: Text("Sentinel will not fabricate object predictions. Install a properly licensed and evaluated Core ML model before enabling advanced classification.")
        )
        .navigationTitle("Object Inspection")
    }
}
