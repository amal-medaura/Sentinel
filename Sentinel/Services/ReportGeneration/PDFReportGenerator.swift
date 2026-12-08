import Foundation
import UIKit

struct ReportRedactionOptions: Sendable {
    var hideRoomLabel = false
    var hideDeviceAddresses = true
    var excludeEvidenceImages = false
}

@MainActor
protocol ReportGenerating {
    func generate(
        report: SecurityReport,
        devices: [NetworkDevice],
        options: ReportRedactionOptions
    ) throws -> Data
}

@MainActor
struct PDFReportGenerator: ReportGenerating {
    func generate(
        report: SecurityReport,
        devices: [NetworkDevice],
        options: ReportRedactionOptions
    ) throws -> Data {
        let page = CGRect(x: 0, y: 0, width: 612, height: 792)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        return renderer.pdfData { context in
            context.beginPage()
            var y: CGFloat = 44
            y = draw("Sentinel Inspection Record", at: y, size: 24, weight: .bold)
            y = draw("Not a certified forensic conclusion", at: y, size: 11, color: .secondaryLabel)
            y += 14
            y = draw("Generated: \(report.generatedAt.formatted(date: .long, time: .standard))", at: y)
            y = draw("Room: \(options.hideRoomLabel ? "[REDACTED]" : report.roomLabel)", at: y)
            y = draw("Assessment: \(report.assessment.category.rawValue)", at: y)
            y = draw("Inspection coverage: \(Int(report.assessment.coverage * 100))%", at: y)
            y += 10
            y = draw("Assessment explanation", at: y, size: 16, weight: .semibold)
            y = drawWrapped(report.assessment.explanation, at: y, page: page)
            y += 12
            y = draw("Observed network advertisements", at: y, size: 16, weight: .semibold)
            if devices.isEmpty {
                y = draw("None recorded. This does not establish that no devices were present.", at: y)
            } else {
                for device in devices.prefix(60) {
                    if y > page.height - 70 { context.beginPage(); y = 44 }
                    let addresses = options.hideDeviceAddresses ? "[redacted]" : device.ipAddresses.sorted().joined(separator: ", ")
                    y = draw("• \(device.hostName ?? "Unnamed") — \(device.classification.category.rawValue), addresses: \(addresses)", at: y, size: 10)
                }
            }
            if y > page.height - 160 { context.beginPage(); y = 44 }
            y += 12
            y = draw("Detection limitations", at: y, size: 16, weight: .semibold)
            _ = drawWrapped(
                "Sentinel records observed signals and inspection coverage. Network isolation, inactive devices, camera filtering, reflections, magnetic interference, non-advertising radios, and silent recorders can prevent or confuse detection. No result guarantees a surveillance-free space.",
                at: y,
                page: page
            )
        }
    }

    private func draw(
        _ text: String,
        at y: CGFloat,
        size: CGFloat = 12,
        weight: UIFont.Weight = .regular,
        color: UIColor = .label
    ) -> CGFloat {
        text.draw(
            at: CGPoint(x: 44, y: y),
            withAttributes: [.font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color]
        )
        return y + size + 8
    }

    private func drawWrapped(_ text: String, at y: CGFloat, page: CGRect) -> CGFloat {
        let bounds = CGRect(x: 44, y: y, width: page.width - 88, height: page.height - y - 44)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 11),
            .foregroundColor: UIColor.label
        ]
        let measured = (text as NSString).boundingRect(
            with: bounds.size,
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: attributes,
            context: nil
        )
        (text as NSString).draw(in: CGRect(origin: bounds.origin, size: measured.size), withAttributes: attributes)
        return y + measured.height + 8
    }
}
