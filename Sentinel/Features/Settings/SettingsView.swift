import SwiftUI
import UIKit

struct SettingsView: View {
    @Bindable var model: AppModel

    var body: some View {
        List {
            Section("Experience") {
                Picker("Mode", selection: $model.preferences.experienceMode) {
                    Text("Beginner").tag(ExperienceMode.beginner)
                    Text("Advanced").tag(ExperienceMode.advanced)
                }
                Toggle("Discreet mode", isOn: $model.preferences.discreetMode)
                Toggle("Finding sounds", isOn: $model.preferences.soundsEnabled)
                    .disabled(model.preferences.discreetMode)
                Toggle("Finding haptics", isOn: $model.preferences.hapticsEnabled)
                    .disabled(model.preferences.discreetMode)
            }
            Section("Security transparency") {
                LabeledContent("Processing", value: "On-device")
                LabeledContent("Automatic uploads", value: "None")
                LabeledContent("External services", value: "None")
                LabeledContent("Account", value: "Not required")
                LabeledContent("Evidence vault", value: model.isVaultLocked ? "Locked" : "Unlocked")
                Button("Open iOS permission settings") {
                    guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                    UIApplication.shared.open(url)
                }
            }
            Section("Router management") {
                NavigationLink("Router capabilities and safety") {
                    RouterCapabilityView(provider: model.container.routerManagement)
                }
            }
            Section("Safety") {
                NavigationLink("What to do after a concerning finding") { EmergencyGuidanceView() }
                Button("Emergency Exit", role: .destructive, action: model.emergencyExit)
            }
            Section("Detection limitations") {
                Text("No phone-only inspection can establish that a space is surveillance-free. Network isolation, inactive devices, filtered infrared, reflections, magnetic interference, and silent recorders all limit detection.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Settings")
    }
}

struct RouterCapabilityView: View {
    let provider: any RouterManagementProviding
    @State private var capabilities: RouterCapabilities?

    var body: some View {
        List {
            if let capabilities {
                LabeledContent("List clients", value: capabilities.canListClients ? "Supported" : "Unavailable")
                LabeledContent("Block/unblock", value: capabilities.canBlock ? "Supported" : "Unavailable")
                LabeledContent("Pause/resume internet", value: capabilities.canPauseInternet ? "Supported" : "Unavailable")
                LabeledContent("Verify changes", value: capabilities.canVerifyActions ? "Supported" : "Unavailable")
            } else {
                ProgressView()
            }
            Section {
                Text("Router integration unavailable. Use the router manufacturer's official app or administration page on networks you own or are explicitly authorized to manage.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Router Management")
        .task { capabilities = try? await provider.capabilities() }
    }
}

private struct EmergencyGuidanceView: View {
    var body: some View {
        List {
            Label("Stop sensitive activities and move to a private or safer location.", systemImage: "figure.walk")
            Label("Do not damage, cover, dismantle, or confront anyone about the object.", systemImage: "hand.raised")
            Label("Photograph what is visible and preserve notes and timestamps safely.", systemImage: "camera")
            Label("Contact property management, the booking platform, or local authorities when appropriate.", systemImage: "phone")
        }
        .navigationTitle("Safety Guidance")
    }
}
