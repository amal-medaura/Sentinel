import SwiftUI

struct DashboardView: View {
    let model: AppModel

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                PrivacyScoreRing(score: model.assessment.inspectionScore, coverage: model.assessment.coverage)
                RiskIndicator(category: model.assessment.category)
                Text(model.assessment.explanation)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                NavigationLink {
                    SmartScanView(model: model)
                } label: {
                    Label("Start Smart Scan", systemImage: "sparkles")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.borderedProminent)
                .tint(SentinelColor.accent)
                .foregroundStyle(.black)

                HStack {
                    Label("Quick Safety Scan", systemImage: "bolt.shield")
                    Spacer()
                    Text("No account required").font(.caption).foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)

                NavigationLink { HotelInspectionView() } label: {
                    ScannerCard(
                        title: "Hotel Room Safety Mode",
                        subtitle: "Offline guided physical inspection",
                        symbol: "bed.double",
                        available: true
                    )
                }
                .buttonStyle(.plain)

                Button(role: .destructive, action: model.emergencyExit) {
                    Label("Emergency Exit", systemImage: "xmark.shield")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                Text("Stops active scans, locks evidence, and returns here. Evidence is not deleted.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle("Sentinel")
        .background(SentinelColor.background.opacity(0.03))
    }
}
