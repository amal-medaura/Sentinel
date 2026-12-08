import XCTest
@testable import Sentinel

final class RouterSafetyPolicyTests: XCTestCase {
    private let fullCapabilities = RouterCapabilities(
        canListClients: true,
        canBlock: true,
        canPauseInternet: true,
        canVerifyActions: true
    )

    func testCurrentManagementDeviceCannotBeBlocked() {
        let client = RouterClient(
            id: "current",
            displayName: "This iPhone",
            addresses: [],
            isCurrentManagementDevice: true,
            isInfrastructure: false,
            accessPaused: false
        )

        XCTAssertThrowsError(try RouterSafetyPolicy().validate(action: .block, client: client, capabilities: fullCapabilities))
    }

    func testUnverifiedProviderCannotBlock() {
        let client = RouterClient(
            id: "client",
            displayName: "Device",
            addresses: [],
            isCurrentManagementDevice: false,
            isInfrastructure: false,
            accessPaused: false
        )
        let unsafeCapabilities = RouterCapabilities(
            canListClients: true,
            canBlock: true,
            canPauseInternet: false,
            canVerifyActions: false
        )

        XCTAssertThrowsError(try RouterSafetyPolicy().validate(action: .block, client: client, capabilities: unsafeCapabilities))
    }
}
