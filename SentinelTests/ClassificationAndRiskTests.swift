import XCTest
@testable import Sentinel

@MainActor
final class ClassificationAndRiskTests: XCTestCase {
    func testRTSPAdvertisementProducesPotentialCameraEvidence() async {
        let device = NetworkDevice(
            hostName: "guest-room-device",
            advertisedServices: ["_rtsp._tcp"],
            discoverySources: [.bonjour]
        )

        let result = await DeviceClassificationEngine().classify(device)

        XCTAssertEqual(result.category, .potentialCamera)
        XCTAssertFalse(result.supportingEvidence.isEmpty)
        XCTAssertTrue(result.limitations.contains { $0.contains("malicious intent") })
        XCTAssertFalse(result.isUserConfirmed)
    }

    func testUnknownDeviceIsNotDeclaredMalicious() async {
        let result = await DeviceClassificationEngine().classify(NetworkDevice(hostName: "device-42"))

        XCTAssertEqual(result.category, .unknown)
        XCTAssertEqual(result.confidence, .low)
    }

    func testIncompleteAssessmentDoesNotReceivePerfectScore() async {
        let assessment = await RiskAssessmentEngine().assess(findings: [], completedTools: [])

        XCTAssertEqual(assessment.category, .insufficientData)
        XCTAssertNil(assessment.inspectionScore)
        XCTAssertEqual(assessment.coverage, 0)
    }

    func testImpactAndConfidenceAreSeparate() async {
        let finding = RiskFinding(
            id: UUID(),
            source: .infrared,
            title: "Persistent bright region",
            explanation: "A bright area persisted across sampled frames.",
            uncertainty: "The camera cannot establish wavelength.",
            confidence: .high,
            potentialImpact: .moderate,
            recommendedNextStep: "Inspect from another angle.",
            userConfirmed: false
        )

        let assessment = await RiskAssessmentEngine().assess(
            findings: [finding],
            completedTools: [.infrared, .lens, .physicalInspection]
        )

        XCTAssertEqual(assessment.category, .furtherInspectionRecommended)
        XCTAssertEqual(assessment.findings.first?.confidence, .high)
        XCTAssertEqual(assessment.findings.first?.potentialImpact, .moderate)
    }

    func testDeduplicationUsesObservedIPAddress() async {
        let deduplicator = DeviceDeduplicator()
        let first = await deduplicator.merge(NetworkDevice(hostName: "first", ipAddresses: ["192.168.1.20"]))
        let merged = await deduplicator.merge(NetworkDevice(hostName: "second", ipAddresses: ["192.168.1.20"], advertisedServices: ["_http._tcp"]))

        XCTAssertEqual(first.id, merged.id)
        XCTAssertTrue(merged.advertisedServices.contains("_http._tcp"))
    }
}
