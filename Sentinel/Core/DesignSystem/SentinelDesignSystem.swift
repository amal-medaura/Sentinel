import SwiftUI

enum SentinelColor {
    static let background = Color(hex: 0x080E19)
    static let surface = Color(hex: 0x142131)
    static let accent = Color(hex: 0x42E2BD)
    static let cyan = Color(hex: 0x38BDF8)
    static let warning = Color(hex: 0xF59E0B)
    static let critical = Color(hex: 0xEF4444)
    static let secondaryText = Color(hex: 0x94A3B8)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

struct ScannerCard: View {
    let title: LocalizedStringKey
    let subtitle: LocalizedStringKey
    let symbol: String
    let available: Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(available ? SentinelColor.accent : .secondary)
                .frame(width: 44, height: 44)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: available ? "chevron.right" : "exclamationmark.circle")
                .accessibilityLabel(available ? "Open" : "Unavailable")
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .contentShape(Rectangle())
    }
}

struct PrivacyScoreRing: View {
    let score: Int?
    let coverage: Double

    var body: some View {
        ZStack {
            Circle().stroke(.secondary.opacity(0.25), lineWidth: 13)
            Circle()
                .trim(from: 0, to: coverage)
                .stroke(SentinelColor.accent, style: StrokeStyle(lineWidth: 13, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack {
                Text(score.map(String.init) ?? "—").font(.system(size: 38, weight: .bold, design: .rounded))
                Text("inspection score").font(.caption).foregroundStyle(.secondary)
            }
        }
        .frame(width: 160, height: 160)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Inspection score \(score.map(String.init) ?? "unavailable"), coverage \(Int(coverage * 100)) percent")
    }
}

struct PermissionStateView: View {
    let title: String
    let message: String
    let action: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "lock.shield")
        } description: {
            Text(message)
        } actions: {
            Button("Review Permission", action: action).buttonStyle(.borderedProminent)
        }
    }
}

struct RiskIndicator: View {
    let category: RiskCategory

    var body: some View {
        Label(label, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .accessibilityLabel("Assessment: \(label)")
    }

    private var label: String {
        switch category {
        case .noConcerningFindings: "No concerning findings observed"
        case .furtherInspectionRecommended: "Further inspection recommended"
        case .multipleConcerningFindings: "Multiple concerning findings"
        case .userConfirmedConcern: "User-confirmed concern"
        case .insufficientData: "Insufficient data"
        }
    }

    private var symbol: String {
        switch category {
        case .noConcerningFindings: "checkmark.shield"
        case .insufficientData: "questionmark.circle"
        default: "exclamationmark.triangle"
        }
    }

    private var color: Color {
        switch category {
        case .noConcerningFindings: SentinelColor.accent
        case .furtherInspectionRecommended, .insufficientData: SentinelColor.warning
        default: SentinelColor.critical
        }
    }
}
