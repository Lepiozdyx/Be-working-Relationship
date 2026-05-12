import SwiftUI
import SwiftData

struct Be_working_RelationshipApp: View {
    var body: some View {
        TabBarView()
            .preferredColorScheme(.light)
            .modelContainer(for: [
                MeetingModel.self,
                CollegueModel.self,
                RehearsalModel.self,
            ])
    }
}
