import SwiftUI

struct HotelInspectionView: View {
    @State private var roomKind: RoomKind = .hotel
    @State private var items = Self.defaultItems

    var body: some View {
        List {
            Section("Space") {
                Picker("Room type", selection: $roomKind) {
                    ForEach(RoomKind.allCases) { Text(label($0)).tag($0) }
                }
            }
            Section {
                Text("Inspect only what is visible and safe. Do not dismantle fixtures, touch exposed wiring, disable smoke detectors, or damage property.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Section("Inspection checklist") {
                ForEach($items) { $item in
                    InspectionChecklistRow(item: $item)
                }
            }
            Section {
                Text("Coverage: \(completedCount) of \(items.count) items reviewed")
                    .accessibilityLabel("Inspection coverage \(completedCount) of \(items.count)")
            }
        }
        .navigationTitle("Room Inspection")
    }

    private var completedCount: Int { items.filter { $0.status != .notStarted }.count }

    private func label(_ room: RoomKind) -> String {
        switch room {
        case .hotel: "Hotel room"
        case .airbnb: "Airbnb"
        case .bedroom: "Bedroom"
        case .bathroom: "Bathroom"
        case .office: "Office"
        case .changingRoom: "Changing room"
        case .custom: "Custom space"
        }
    }

    private static let defaultItems: [InspectionItem] = [
        .init(id: UUID(), objectName: "Smoke and safety detectors", guidance: "Visually check for unusual openings or duplicate devices. Never cover or disable them.", recommendedTool: .lens, status: .notStarted, notes: ""),
        .init(id: UUID(), objectName: "Clocks and bedside electronics", guidance: "Look from different angles for small apertures or unexpected reflections.", recommendedTool: .lens, status: .notStarted, notes: ""),
        .init(id: UUID(), objectName: "USB chargers and power adapters", guidance: "Check for unexpected openings, labels, and ownership without opening the device.", recommendedTool: .physicalInspection, status: .notStarted, notes: ""),
        .init(id: UUID(), objectName: "Mirrors and picture frames", guidance: "Inspect edges and nearby objects; mirrors themselves commonly produce bright reflections.", recommendedTool: .lens, status: .notStarted, notes: ""),
        .init(id: UUID(), objectName: "Air vents and decorative objects", guidance: "Use a flashlight from safe viewing angles. Do not reach into vents.", recommendedTool: .physicalInspection, status: .notStarted, notes: ""),
        .init(id: UUID(), objectName: "Network-connected equipment", guidance: "Compare observed advertisements with devices expected in the room.", recommendedTool: .network, status: .notStarted, notes: "")
    ]
}

struct InspectionChecklistRow: View {
    @Binding var item: InspectionItem
    @State private var expanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $expanded) {
            Text(item.guidance).font(.footnote).foregroundStyle(.secondary)
            Picker("Status", selection: $item.status) {
                ForEach(InspectionStatus.allCases, id: \.self) { Text(statusLabel($0)).tag($0) }
            }
            TextField("Optional notes", text: $item.notes, axis: .vertical)
        } label: {
            HStack {
                Image(systemName: statusSymbol)
                    .foregroundStyle(item.status == .needsReview ? SentinelColor.warning : SentinelColor.accent)
                Text(item.objectName)
            }
        }
    }

    private var statusSymbol: String {
        switch item.status {
        case .notStarted: "circle"
        case .inspected: "checkmark.circle.fill"
        case .needsReview: "exclamationmark.triangle.fill"
        case .skipped: "forward.circle"
        }
    }

    private func statusLabel(_ status: InspectionStatus) -> String {
        switch status {
        case .notStarted: "Not started"
        case .inspected: "Inspected"
        case .needsReview: "Needs review"
        case .skipped: "Skipped"
        }
    }
}
