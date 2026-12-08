import Foundation

protocol RouterManagementProviding: Sendable {
    func capabilities() async throws -> RouterCapabilities
    func authenticate() async throws
    func clients() async throws -> [RouterClient]
    func block(clientID: String) async throws -> RouterActionResult
    func unblock(clientID: String) async throws -> RouterActionResult
    func pauseInternet(clientID: String) async throws -> RouterActionResult
    func resumeInternet(clientID: String) async throws -> RouterActionResult
    func logout() async
}

/// Safe fallback used until a router exposes a verified, documented management API.
/// It never claims to execute or verify an access-control operation.
struct ManualRouterManagementProvider: RouterManagementProviding {
    func capabilities() async throws -> RouterCapabilities {
        RouterCapabilities(canListClients: false, canBlock: false, canPauseInternet: false, canVerifyActions: false)
    }

    func authenticate() async throws { throw SentinelError.unsupportedRouterOperation }
    func clients() async throws -> [RouterClient] { throw SentinelError.unsupportedRouterOperation }
    func block(clientID: String) async throws -> RouterActionResult { throw SentinelError.unsupportedRouterOperation }
    func unblock(clientID: String) async throws -> RouterActionResult { throw SentinelError.unsupportedRouterOperation }
    func pauseInternet(clientID: String) async throws -> RouterActionResult { throw SentinelError.unsupportedRouterOperation }
    func resumeInternet(clientID: String) async throws -> RouterActionResult { throw SentinelError.unsupportedRouterOperation }
    func logout() async {}
}

struct RouterSafetyPolicy: Sendable {
    func validate(action: RouterAction, client: RouterClient, capabilities: RouterCapabilities) throws {
        guard !client.isCurrentManagementDevice, !client.isInfrastructure else {
            throw SentinelError.unsupportedRouterOperation
        }
        switch action {
        case .block, .unblock:
            guard capabilities.canBlock && capabilities.canVerifyActions else {
                throw SentinelError.unsupportedRouterOperation
            }
        case .pauseInternet, .resumeInternet:
            guard capabilities.canPauseInternet && capabilities.canVerifyActions else {
                throw SentinelError.unsupportedRouterOperation
            }
        }
    }
}

enum RouterAction: String, Sendable {
    case block, unblock, pauseInternet, resumeInternet
}
