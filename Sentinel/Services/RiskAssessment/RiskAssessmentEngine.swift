import Foundation

protocol RiskAssessing: Sendable {
    func assess(findings: [RiskFinding], completedTools: Set<ScannerTool>) async -> PrivacyAssessment
}

struct RiskAssessmentEngine: RiskAssessing {
    private let expectedTools = Set(ScannerTool.allCases)

    func assess(findings: [RiskFinding], completedTools: Set<ScannerTool>) async -> PrivacyAssessment {
        let coverage = Double(completedTools.count) / Double(expectedTools.count)
        let confirmed = findings.contains(where: \.userConfirmed)
        let concerning = findings.filter { $0.potentialImpact != .low }
        let category: RiskCategory
        if confirmed {
            category = .userConfirmedConcern
        } else if coverage < 0.25 {
            category = .insufficientData
        } else if concerning.count >= 2 {
            category = .multipleConcerningFindings
        } else if concerning.count == 1 {
            category = .furtherInspectionRecommended
        } else {
            category = .noConcerningFindings
        }

        // This is an inspection completeness/attention indicator, not a safety probability.
        let score: Int? = coverage < 0.25 ? nil : max(
            0,
            min(100, Int(coverage * 100) - concerning.reduce(0) { partial, finding in
                partial + impactPenalty(finding.potentialImpact) * confidenceMultiplier(finding.confidence)
            })
        )
        return PrivacyAssessment(
            category: category,
            inspectionScore: score,
            coverage: coverage,
            findings: findings,
            generatedAt: .now,
            explanation: explanation(for: category, coverage: coverage)
        )
    }

    private func impactPenalty(_ impact: PrivacyImpact) -> Int {
        switch impact { case .low: 2; case .moderate: 10; case .high: 20 }
    }

    private func confidenceMultiplier(_ confidence: ConfidenceLevel) -> Int {
        switch confidence { case .low: 1; case .medium: 2; case .high: 3 }
    }

    private func explanation(for category: RiskCategory, coverage: Double) -> String {
        let coverageText = "\(Int(coverage * 100))% of available inspection methods completed."
        return switch category {
        case .noConcerningFindings: "No concerning findings were observed. This does not prove the room is surveillance-free. \(coverageText)"
        case .furtherInspectionRecommended: "One observation warrants further inspection. \(coverageText)"
        case .multipleConcerningFindings: "Multiple observations warrant careful follow-up. \(coverageText)"
        case .userConfirmedConcern: "A user-confirmed concern was recorded. Move to a safer place and preserve evidence without dismantling the object."
        case .insufficientData: "There is not enough inspection coverage to provide a useful assessment. \(coverageText)"
        }
    }
}
