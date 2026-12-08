import Foundation

enum SentinelError: LocalizedError, Sendable {
    case permissionDenied(PermissionKind)
    case hardwareUnavailable(String)
    case noWiFi
    case networkIsolated
    case timedOut
    case cancelled
    case missingMLModel
    case invalidRouterCredentials
    case unsupportedRouterOperation
    case routerVerificationFailed
    case storageFailure
    case encryptionFailure
    case reportGenerationFailure

    var errorDescription: String? {
        switch self {
        case .permissionDenied(let kind): "\(kind.displayName) access is denied."
        case .hardwareUnavailable(let component): "\(component) is unavailable on this device."
        case .noWiFi: "Connect to a Wi-Fi network you are authorized to inspect."
        case .networkIsolated: "The network may isolate clients, so not all devices can be discovered."
        case .timedOut: "The operation timed out."
        case .cancelled: "The operation was cancelled."
        case .missingMLModel: "No validated object-recognition model is installed."
        case .invalidRouterCredentials: "The router rejected the administrator credentials."
        case .unsupportedRouterOperation: "This router does not expose that operation through a documented interface."
        case .routerVerificationFailed: "The router did not confirm the requested change."
        case .storageFailure: "The local record could not be stored."
        case .encryptionFailure: "The evidence could not be protected."
        case .reportGenerationFailure: "The inspection report could not be generated."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .permissionDenied: "Open Settings and allow access, or continue with another inspection method."
        case .noWiFi: "Join the local Wi-Fi network and retry."
        case .networkIsolated: "Continue with optical and physical inspection tools."
        case .missingMLModel: "Use the guided physical inspection until a licensed model is installed."
        case .invalidRouterCredentials: "Verify the router address and administrator account."
        default: "Retry the operation. If it persists, use another available inspection method."
        }
    }
}
