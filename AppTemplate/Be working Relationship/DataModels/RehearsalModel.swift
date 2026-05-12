import SwiftData
import Foundation

@Model
class RehearsalModel {
    var id = UUID()
    var createdAt: Date = Date()

    var colleagueID: UUID
    var purpose: String
    var problem: String
    var impact: String
    var solution: String
    var isReady: Bool

    init(id: UUID = UUID(), colleagueID: UUID, purpose: String = "",
         problem: String = "", impact: String = "", solution: String = "",
         isReady: Bool = false) {
        self.id = id
        self.colleagueID = colleagueID
        self.purpose = purpose
        self.problem = problem
        self.impact = impact
        self.solution = solution
        self.isReady = isReady
    }
}
