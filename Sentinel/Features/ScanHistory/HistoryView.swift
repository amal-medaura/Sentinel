import SwiftUI

struct HistoryView: View {
    var body: some View {
        ContentUnavailableView(
            "No saved inspections",
            systemImage: "clock.badge.questionmark",
            description: Text("Completed inspections and user-saved evidence will appear here. Sentinel never inserts demonstration findings into production history.")
        )
        .navigationTitle("History")
    }
}
