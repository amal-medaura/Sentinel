import SwiftUI

struct OnboardingView: View {
    let completion: () -> Void
    @State private var page = 0

    private let pages: [(String, String, String)] = [
        ("Privacy through evidence", "Sentinel combines independent inspection methods. No single phone sensor can find every surveillance device.", "shield.lefthalf.filled"),
        ("Honest limitations", "Bright reflections, electronics, and unknown network devices have ordinary explanations. Findings are prompts to inspect—not proof of recording.", "checkmark.seal"),
        ("Local by default", "Camera frames, sound analysis, classifications, and encrypted evidence remain on this device unless you explicitly export them.", "iphone.and.arrow.forward"),
        ("Inspect safely", "Never dismantle electrical fixtures, disable safety equipment, damage property, or confront another person. Move to safety when concerned.", "figure.walk")
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: [SentinelColor.background, SentinelColor.surface], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 28) {
                Spacer()
                Image(systemName: pages[page].2)
                    .font(.system(size: 66))
                    .foregroundStyle(SentinelColor.accent)
                    .accessibilityHidden(true)
                Text(pages[page].0)
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                Text(pages[page].1)
                    .font(.title3)
                    .foregroundStyle(SentinelColor.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
                Button(page == pages.count - 1 ? "Start Quick Safety Scan" : "Continue") {
                    if page == pages.count - 1 { completion() } else { page += 1 }
                }
                .buttonStyle(.borderedProminent)
                .tint(SentinelColor.accent)
                .foregroundStyle(.black)
                .controlSize(.large)
                .frame(minHeight: 44)
                Button("Skip introduction", action: completion)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .foregroundStyle(.white)
        }
    }
}
