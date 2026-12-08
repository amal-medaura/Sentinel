import Foundation

enum ConfidenceLevel: String, Codable, Sendable, CaseIterable {
    case low, medium, high
}

enum DeviceCategory: String, Codable, Sendable, CaseIterable, Identifiable {
    case potentialCamera, networkVideoRecorder, potentialAudioDevice
    case smartSpeaker, smartTelevision, router, accessPoint
    case mobileDevice, computer, printer, genericIoT, unknown

    var id: Self { self }
}

enum DiscoverySource: String, Codable, Sendable, CaseIterable {
    case bonjour, router, bluetooth, user
}

struct DeviceEvidence: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let kind: Kind
    let summary: String
    let weight: Double

    enum Kind: String, Codable, Sendable {
        case advertisedService, hostname, manufacturer, model, routerMetadata, userConfirmation
    }

    init(id: UUID = UUID(), kind: Kind, summary: String, weight: Double) {
        self.id = id
        self.kind = kind
        self.summary = summary
        self.weight = min(max(weight, -1), 1)
    }
}

struct DeviceClassification: Codable, Hashable, Sendable {
    let category: DeviceCategory
    let confidence: ConfidenceLevel
    let supportingEvidence: [DeviceEvidence]
    let contradictoryEvidence: [DeviceEvidence]
    let limitations: [String]
    let recommendedAction: String
    let isUserConfirmed: Bool
}

struct NetworkDevice: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    var hostName: String?
    var ipAddresses: Set<String>
    var manufacturer: String?
    var model: String?
    var advertisedServices: Set<String>
    var discoverySources: Set<DiscoverySource>
    var firstSeen: Date
    var lastSeen: Date
    var classification: DeviceClassification
    var isTrusted: Bool

    init(
        id: UUID = UUID(),
        hostName: String? = nil,
        ipAddresses: Set<String> = [],
        manufacturer: String? = nil,
        model: String? = nil,
        advertisedServices: Set<String> = [],
        discoverySources: Set<DiscoverySource> = [],
        firstSeen: Date = .now,
        lastSeen: Date = .now,
        classification: DeviceClassification = .unknown,
        isTrusted: Bool = false
    ) {
        self.id = id
        self.hostName = hostName
        self.ipAddresses = ipAddresses
        self.manufacturer = manufacturer
        self.model = model
        self.advertisedServices = advertisedServices
        self.discoverySources = discoverySources
        self.firstSeen = firstSeen
        self.lastSeen = lastSeen
        self.classification = classification
        self.isTrusted = isTrusted
    }
}

extension DeviceClassification {
    static let unknown = DeviceClassification(
        category: .unknown,
        confidence: .low,
        supportingEvidence: [],
        contradictoryEvidence: [],
        limitations: ["Only advertised metadata is available; identity is unverified."],
        recommendedAction: "Compare this device with equipment you own or expect.",
        isUserConfirmed: false
    )
}

struct NetworkScanSession: Codable, Sendable, Identifiable {
    let id: UUID
    let startedAt: Date
    var endedAt: Date?
    var devices: [NetworkDevice]
    var interruptionReason: String?
}

struct BluetoothDevice: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    var name: String?
    var serviceUUIDs: [String]
    var manufacturerDataDigest: String?
    var latestRSSI: Int
    var signalHistory: [Int]
    var firstSeen: Date
    var lastSeen: Date
    var isWatched: Bool
}

struct SensorMeasurement: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let timestamp: Date
    let x: Double
    let y: Double
    let z: Double
    let magnitude: Double
}

enum ObservationKind: String, Codable, Sendable {
    case infraredCandidate, opticalReflection, acousticAnomaly, objectCandidate, magneticAnomaly
}

struct ScannerObservation: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let kind: ObservationKind
    let timestamp: Date
    let confidence: ConfidenceLevel
    let explanation: String
    let uncertainty: String
}

typealias InfraredObservation = ScannerObservation
typealias OpticalObservation = ScannerObservation
typealias AcousticObservation = ScannerObservation
typealias ObjectDetectionResult = ScannerObservation

enum InspectionStatus: String, Codable, Sendable, CaseIterable {
    case notStarted, inspected, needsReview, skipped
}

struct InspectionItem: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let objectName: String
    let guidance: String
    let recommendedTool: ScannerTool
    var status: InspectionStatus
    var notes: String
    var evidenceID: UUID?
}

enum RoomKind: String, Codable, Sendable, CaseIterable, Identifiable {
    case hotel, airbnb, bedroom, bathroom, office, changingRoom, custom
    var id: Self { self }
}

struct InspectionSession: Codable, Sendable, Identifiable {
    let id: UUID
    let roomKind: RoomKind
    var roomLabel: String
    let startedAt: Date
    var completedAt: Date?
    var items: [InspectionItem]
}

enum ScannerTool: String, Codable, Sendable, CaseIterable, Identifiable {
    case network, infrared, lens, magnetic, bluetooth, acoustic, object, physicalInspection
    var id: Self { self }
}

enum RiskCategory: String, Codable, Sendable, CaseIterable {
    case noConcerningFindings, furtherInspectionRecommended, multipleConcerningFindings
    case userConfirmedConcern, insufficientData
}

enum PrivacyImpact: String, Codable, Sendable { case low, moderate, high }

struct RiskFinding: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let source: ScannerTool
    let title: String
    let explanation: String
    let uncertainty: String
    let confidence: ConfidenceLevel
    let potentialImpact: PrivacyImpact
    let recommendedNextStep: String
    let userConfirmed: Bool
}

struct PrivacyAssessment: Codable, Sendable {
    let category: RiskCategory
    let inspectionScore: Int?
    let coverage: Double
    let findings: [RiskFinding]
    let generatedAt: Date
    let explanation: String
}

struct EvidenceRecord: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let originalCaptureDate: Date
    let createdAt: Date
    let mediaType: MediaType
    let encryptedFileName: String
    let originalSHA256: String
    let scanSessionID: UUID?
    var roomLabel: String?
    var notes: String
    var modificationHistory: [Date]

    enum MediaType: String, Codable, Sendable { case photograph, observation, report }
}

struct TrustedDevice: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let stableUserLabel: String
    let matchingHostName: String?
    let createdAt: Date
}

struct RouterCapabilities: Codable, Hashable, Sendable {
    let canListClients: Bool
    let canBlock: Bool
    let canPauseInternet: Bool
    let canVerifyActions: Bool
}

struct RouterClient: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let displayName: String
    let addresses: [String]
    let isCurrentManagementDevice: Bool
    let isInfrastructure: Bool
    let accessPaused: Bool
}

struct RouterActionResult: Codable, Hashable, Sendable {
    let requestedClientID: String
    let action: String
    let routerConfirmed: Bool
    let message: String
}

struct SecurityReport: Codable, Sendable, Identifiable {
    let id: UUID
    let generatedAt: Date
    let roomLabel: String
    let assessment: PrivacyAssessment
    let methodsUsed: Set<ScannerTool>
    let evidenceIDs: [UUID]
}

enum ExperienceMode: String, Codable, Sendable, CaseIterable { case beginner, advanced }

struct UserPreferences: Codable, Sendable {
    var experienceMode: ExperienceMode = .beginner
    var discreetMode = false
    var soundsEnabled = true
    var hapticsEnabled = true
    var evidenceRetentionDays: Int? = nil
}
