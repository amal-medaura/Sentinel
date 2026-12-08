import AVFoundation
import CoreBluetooth
import Foundation
import LocalAuthentication
import Observation
@preconcurrency import UserNotifications

enum PermissionKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case localNetwork, camera, bluetooth, microphone, notifications, biometrics

    var id: Self { self }
    var displayName: String {
        switch self {
        case .localNetwork: "Local Network"
        case .camera: "Camera"
        case .bluetooth: "Bluetooth"
        case .microphone: "Microphone"
        case .notifications: "Notifications"
        case .biometrics: "Face ID or device authentication"
        }
    }
}

enum PermissionStatus: String, Codable, Sendable {
    case notDetermined, authorized, denied, restricted, unavailable
}

protocol PermissionProviding: Sendable {
    func status(for permission: PermissionKind) async -> PermissionStatus
    func request(_ permission: PermissionKind) async -> PermissionStatus
}

actor SystemPermissionProvider: PermissionProviding {
    func status(for permission: PermissionKind) async -> PermissionStatus {
        switch permission {
        case .camera:
            return map(AVCaptureDevice.authorizationStatus(for: .video))
        case .microphone:
            return map(AVCaptureDevice.authorizationStatus(for: .audio))
        case .bluetooth:
            return switch CBManager.authorization {
            case .allowedAlways: .authorized
            case .denied: .denied
            case .restricted: .restricted
            case .notDetermined: .notDetermined
            @unknown default: .unavailable
            }
        case .notifications:
            let value = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            return switch value {
            case .authorized, .provisional, .ephemeral: .authorized
            case .denied: .denied
            case .notDetermined: .notDetermined
            @unknown default: .unavailable
            }
        case .biometrics:
            var error: NSError?
            return LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) ? .authorized : .unavailable
        case .localNetwork:
            // iOS intentionally exposes no read-only local-network permission status API.
            // A user-initiated Bonjour operation is the supported contextual prompt.
            return .notDetermined
        }
    }

    func request(_ permission: PermissionKind) async -> PermissionStatus {
        switch permission {
        case .camera:
            return await AVCaptureDevice.requestAccess(for: .video) ? .authorized : .denied
        case .microphone:
            return await AVCaptureDevice.requestAccess(for: .audio) ? .authorized : .denied
        case .notifications:
            do {
                return try await UNUserNotificationCenter.current()
                    .requestAuthorization(options: [.alert, .sound]) ? .authorized : .denied
            } catch {
                return .denied
            }
        case .bluetooth, .localNetwork:
            // These prompts are initiated by constructing and using their manager/browser.
            return await status(for: permission)
        case .biometrics:
            let context = LAContext()
            do {
                return try await context.evaluatePolicy(
                    .deviceOwnerAuthentication,
                    localizedReason: "Unlock your local Sentinel evidence vault"
                ) ? .authorized : .denied
            } catch {
                return .denied
            }
        }
    }

    private func map(_ status: AVAuthorizationStatus) -> PermissionStatus {
        switch status {
        case .authorized: .authorized
        case .denied: .denied
        case .restricted: .restricted
        case .notDetermined: .notDetermined
        @unknown default: .unavailable
        }
    }
}
