import Observation
import SwiftUI

@main
struct SentinelApp: App {
    @State private var model = AppModel(container: .live())
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(model: model)
                .preferredColorScheme(model.preferences.discreetMode ? .dark : nil)
                .privacySensitive()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { model.lockSensitiveContent() }
        }
    }
}

@MainActor
@Observable
final class AppModel {
    enum Tab: Hashable { case home, scan, history, settings }

    let container: AppContainer
    var selectedTab: Tab = .home
    var hasCompletedOnboarding: Bool
    var isVaultLocked = true
    var preferences = UserPreferences()
    var assessment = PrivacyAssessment(
        category: .insufficientData,
        inspectionScore: nil,
        coverage: 0,
        findings: [],
        generatedAt: .now,
        explanation: "Complete one or more inspection methods to create an evidence-based assessment."
    )

    init(container: AppContainer) {
        self.container = container
        self.hasCompletedOnboarding = UserDefaults.standard.bool(forKey: "onboarding.completed")
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        UserDefaults.standard.set(true, forKey: "onboarding.completed")
    }

    func emergencyExit() {
        Task { await container.networkDiscovery.cancel() }
        isVaultLocked = true
        selectedTab = .home
        NotificationCenter.default.post(name: .sentinelEmergencyExit, object: nil)
    }

    func lockSensitiveContent() { isVaultLocked = true }
}

extension Notification.Name {
    static let sentinelEmergencyExit = Notification.Name("org.sentinelprivacy.emergencyExit")
}

struct RootView: View {
    @Bindable var model: AppModel

    var body: some View {
        Group {
            if model.hasCompletedOnboarding {
                TabView(selection: $model.selectedTab) {
                    NavigationStack { DashboardView(model: model) }
                        .tabItem { Label("Home", systemImage: "shield") }
                        .tag(AppModel.Tab.home)
                    NavigationStack { ScannerHubView(model: model) }
                        .tabItem { Label("Scan", systemImage: "viewfinder") }
                        .tag(AppModel.Tab.scan)
                    NavigationStack { HistoryView() }
                        .tabItem { Label("History", systemImage: "clock") }
                        .tag(AppModel.Tab.history)
                    NavigationStack { SettingsView(model: model) }
                        .tabItem { Label("Settings", systemImage: "gearshape") }
                        .tag(AppModel.Tab.settings)
                }
                .tint(SentinelColor.accent)
            } else {
                OnboardingView(completion: model.completeOnboarding)
            }
        }
    }
}
