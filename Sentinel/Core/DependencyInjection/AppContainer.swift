import Foundation

struct AppContainer: Sendable {
    let permissions: any PermissionProviding
    let networkDiscovery: any NetworkDiscovering
    let deviceClassifier: any DeviceClassifying
    let riskAssessment: any RiskAssessing
    let evidenceVault: any EvidenceVaultProviding
    let routerManagement: any RouterManagementProviding

    static func live() -> AppContainer {
        AppContainer(
            permissions: SystemPermissionProvider(),
            networkDiscovery: BonjourNetworkDiscoveryService(),
            deviceClassifier: DeviceClassificationEngine(),
            riskAssessment: RiskAssessmentEngine(),
            evidenceVault: EncryptedEvidenceVault(),
            routerManagement: ManualRouterManagementProvider()
        )
    }
}
