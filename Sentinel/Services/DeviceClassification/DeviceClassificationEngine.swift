import Foundation

protocol DeviceClassifying: Sendable {
    func classify(_ device: NetworkDevice) async -> DeviceClassification
}

struct DeviceClassificationEngine: DeviceClassifying {
    private struct Signature: Sendable {
        let token: String
        let category: DeviceCategory
        let explanation: String
        let weight: Double
    }

    // Conservative, public protocol indicators. A match indicates capability, never intent.
    private let signatures: [Signature] = [
        .init(token: "_rtsp._tcp", category: .potentialCamera, explanation: "Advertises RTSP video transport", weight: 0.65),
        .init(token: "_airplay._tcp", category: .smartTelevision, explanation: "Advertises AirPlay", weight: 0.45),
        .init(token: "_googlecast._tcp", category: .smartTelevision, explanation: "Advertises Google Cast", weight: 0.5),
        .init(token: "_ipp._tcp", category: .printer, explanation: "Advertises Internet Printing Protocol", weight: 0.8),
        .init(token: "camera", category: .potentialCamera, explanation: "Advertised hostname contains a camera-related term", weight: 0.3),
        .init(token: "nvr", category: .networkVideoRecorder, explanation: "Advertised hostname contains an NVR-related term", weight: 0.4),
        .init(token: "router", category: .router, explanation: "Advertised hostname contains a router-related term", weight: 0.35)
    ]

    func classify(_ device: NetworkDevice) async -> DeviceClassification {
        let normalized = ([device.hostName, device.manufacturer, device.model].compactMap { $0 }
            + device.advertisedServices).joined(separator: " ").lowercased()
        let matches = signatures.filter { normalized.contains($0.token) }
        guard let strongest = matches.max(by: { $0.weight < $1.weight }) else {
            return .unknown
        }

        let evidence = matches.map {
            DeviceEvidence(
                kind: $0.token.hasPrefix("_") ? .advertisedService : .hostname,
                summary: $0.explanation,
                weight: $0.weight
            )
        }
        let score = matches.filter { $0.category == strongest.category }.reduce(0) { $0 + $1.weight }
        let confidence: ConfidenceLevel = score >= 1.1 ? .high : score >= 0.6 ? .medium : .low
        return DeviceClassification(
            category: strongest.category,
            confidence: confidence,
            supportingEvidence: evidence,
            contradictoryEvidence: [],
            limitations: [
                "Advertised metadata can be missing, generic, stale, or spoofed.",
                "Device capability does not establish secret recording or malicious intent."
            ],
            recommendedAction: strongest.category == .potentialCamera
                ? "Identify the device owner and physically inspect expected camera locations."
                : "Compare the device with equipment expected in this room.",
            isUserConfirmed: false
        )
    }
}

actor DeviceDeduplicator {
    private var devices: [UUID: NetworkDevice] = [:]

    func merge(_ incoming: NetworkDevice) -> NetworkDevice {
        let match = devices.values.first {
            (!$0.ipAddresses.isDisjoint(with: incoming.ipAddresses) && !incoming.ipAddresses.isEmpty)
            || ($0.hostName != nil && $0.hostName?.caseInsensitiveCompare(incoming.hostName ?? "") == .orderedSame)
        }
        guard var existing = match else {
            devices[incoming.id] = incoming
            return incoming
        }
        existing.ipAddresses.formUnion(incoming.ipAddresses)
        existing.advertisedServices.formUnion(incoming.advertisedServices)
        existing.discoverySources.formUnion(incoming.discoverySources)
        existing.lastSeen = max(existing.lastSeen, incoming.lastSeen)
        if existing.hostName == nil { existing.hostName = incoming.hostName }
        devices[existing.id] = existing
        return existing
    }

    func reset() { devices.removeAll(keepingCapacity: true) }
}
