import SwiftData
import Foundation

@Model
class MeetingModel {
    var id = UUID()
    var date: Date
    var collegues: [UUID]
    
    var topic: String
    var emotion: Emotion
    var energyBalance: Int
    var reason: String
    var reflection: String?
    
    init(id: UUID = UUID(), date: Date, collegues: [UUID], topic: String, emotion: Emotion, energyBalance: Int, reason: String, reflection: String? = nil) {
        self.id = id
        self.date = date
        self.collegues = collegues
        self.topic = topic
        self.emotion = emotion
        self.energyBalance = energyBalance
        self.reason = reason
        self.reflection = reflection
    }
}

enum Emotion: String, CaseIterable, Codable {
    case tension, joy, respect, understanding, irration, anxiety
}

@Model
class CollegueModel {
    var id = UUID()
    
    var name: String
    var photo: Data?
    var department: String
    var jobTitle: String
    var gender: Gender
    
    init(id: UUID = UUID(), name: String, photo: Data? = nil, department: String, jobTitle: String, gender: Gender) {
        self.id = id
        self.name = name
        self.photo = photo
        self.department = department
        self.jobTitle = jobTitle
        self.gender = gender
    }
}

enum Gender: String, CaseIterable, Codable {
    case male, female
}
