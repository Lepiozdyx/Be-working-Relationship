import SwiftUI
import SwiftData
import PhotosUI

// MARK: - Emotion helpers
extension Emotion {
    var emoji: String {
        switch self {
        case .tension:      return "😤"
        case .joy:          return "😊"
        case .respect:      return "🙏"
        case .understanding: return "🤝"
        case .irration:     return "😒"
        case .anxiety:      return "😰"
        }
    }

    var label: String {
        switch self {
        case .tension:      return "Tension"
        case .joy:          return "Joy"
        case .respect:      return "Respect"
        case .understanding: return "Understanding"
        case .irration:     return "Irritation"
        case .anxiety:      return "Anxiety"
        }
    }
}

// MARK: - Meetings List
struct MeetingsView: View {
    @Query(sort: \MeetingModel.date, order: .reverse) private var meetings: [MeetingModel]
    @Query private var colleagues: [CollegueModel]
    @State private var showNew = false
    @State private var selected: MeetingModel? = nil

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let df: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "dd.MM.yyyy"; return f
    }()

    func colleagueName(_ id: UUID) -> String {
        colleagues.first { $0.id == id }?.name ?? "Unknown"
    }

    func firstColleague(_ meeting: MeetingModel) -> CollegueModel? {
        meeting.collegues.compactMap { id in colleagues.first { $0.id == id } }.first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                if meetings.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 48))
                            .foregroundColor(accent.opacity(0.5))
                        Text("No meetings yet")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.black.opacity(0.6))
                        Text("Tap + to log your first meeting")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 0) {
                            ForEach(meetings) { meeting in
                                Button(action: { selected = meeting }) {
                                    MeetingRow(
                                        meeting: meeting,
                                        colleague: firstColleague(meeting),
                                        colleagueName: meeting.collegues.first.map { colleagueName($0) } ?? "",
                                        df: df
                                    )
                                }
                                .buttonStyle(.plain)
                                Divider().padding(.leading, 80)
                            }
                        }
                        .background(Color.white)
                        .cornerRadius(14)
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        Spacer(minLength: 100.fitH)
                    }
                }
            }
            .navigationTitle("Meetings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showNew = true }) {
                        ZStack {
                            Circle().fill(accent).frame(width: 32, height: 32)
                            Image(systemName: "plus").font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showNew) { MeetingFormView(meeting: nil) }
        .sheet(item: $selected) { m in MeetingFormView(meeting: m) }
    }
}

struct MeetingRow: View {
    let meeting: MeetingModel
    let colleague: CollegueModel?
    let colleagueName: String
    let df: DateFormatter

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)

    var energyLabel: String {
        let e = meeting.energyBalance
        return e >= 0 ? "+\(e)" : "\(e)"
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(accent.opacity(0.85)).frame(width: 56, height: 56)
                if let data = colleague?.photo, let ui = UIImage(data: data) {
                    Image(uiImage: ui)
                        .resizable().scaledToFill()
                        .frame(width: 56, height: 56).clipShape(Circle())
                } else {
                    Text(meeting.emotion.emoji).font(.system(size: 28))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(meeting.topic)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.black)
                Text(colleagueName)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
                Text("Data: \(df.string(from: meeting.date))")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }

            Spacer()

            Text(energyLabel)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Capsule().fill(accent))
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
    }
}

// MARK: - Meeting Form (Create / Edit)
struct MeetingFormView: View {
    let existingMeeting: MeetingModel?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var colleagues: [CollegueModel]

    @State private var selectedColleague: CollegueModel? = nil
    @State private var date = Date()
    @State private var topic = ""
    @State private var emotion: Emotion = .joy
    @State private var energyBalance: Double = 0
    @State private var reason = ""
    @State private var reflection = ""
    @State private var showColleaguePicker = false
    @State private var showNewColleague = false
    @State private var showDeleteAlert = false

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let fieldBorder = Color(red: 0.93, green: 0.33, blue: 0.14).opacity(0.4)
    private let reasons = ["Endless dispute", "Deadline pressure", "Misunderstanding", "Project discussion", "Feedback", "Planning"]

    var title: String { existingMeeting == nil ? "New Meeting" : "Edit Meeting" }
    var canSave: Bool { selectedColleague != nil && !topic.trimmingCharacters(in: .whitespaces).isEmpty }

    init(meeting: MeetingModel?) {
        self.existingMeeting = meeting
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        // Colleague picker
                        fieldLabel("Choose a colleague")
                        VStack(spacing: 6) {
                            Button(action: { showColleaguePicker = true }) {
                                HStack {
                                    Text(selectedColleague?.name ?? "")
                                        .font(.system(size: 15))
                                        .foregroundColor(selectedColleague != nil ? .black : .gray)
                                    Spacer()
                                    Image(systemName: "chevron.down")
                                        .font(.system(size: 13)).foregroundColor(.gray)
                                }
                                .padding(.horizontal, 14).padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 10)
                                    .stroke(fieldBorder, lineWidth: 1))
                            }

                            HStack {
                                Spacer()
                                Button(action: { showNewColleague = true }) {
                                    Text("+ Add a new colleague")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 14).padding(.vertical, 7)
                                        .background(Capsule().fill(accent))
                                }
                            }
                        }

                        // Date
                        fieldLabel("Date")
                        HStack {
                            DatePicker("", selection: $date, displayedComponents: .date)
                                .datePickerStyle(.compact).labelsHidden()
                            Spacer()
                            Image(systemName: "calendar").foregroundColor(.gray)
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1))

                        // Topic
                        fieldLabel("Topic")
                        TextField("We discussed the deadline", text: $topic)
                            .padding(.horizontal, 14).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .stroke(topic.isEmpty ? Color.gray.opacity(0.3) : accent, lineWidth: 1))

                        // Emotion
                        fieldLabel("Choose an emotion")
                        HStack(spacing: 0) {
                            ForEach(Emotion.allCases, id: \.self) { e in
                                Button(action: { emotion = e }) {
                                    VStack(spacing: 4) {
                                        Text(e.emoji).font(.system(size: 28))
                                            .padding(6)
                                            .background(emotion == e
                                                ? accent.opacity(0.2)
                                                : Color.clear)
                                            .cornerRadius(10)
                                        Text(e.label)
                                            .font(.system(size: 9))
                                            .foregroundColor(emotion == e ? accent : .gray)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1))

                        // Energy balance
                        fieldLabel("Energy balance")
                        VStack(spacing: 6) {
                            HStack {
                                Spacer()
                                Text("\(Int(energyBalance))")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(accent)
                            }
                            Slider(value: $energyBalance, in: -5...5, step: 1)
                                .accentColor(accent)
                            HStack {
                                Text("-5").font(.system(size: 12)).foregroundColor(.gray)
                                Spacer()
                                Text("+5").font(.system(size: 12)).foregroundColor(.gray)
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1))

                        // Reason
                        fieldLabel("Reason")
                        Menu {
                            ForEach(reasons, id: \.self) { r in
                                Button(r) { reason = r }
                            }
                        } label: {
                            HStack {
                                Text(reason.isEmpty ? "Endless dispute" : reason)
                                    .font(.system(size: 15))
                                    .foregroundColor(reason.isEmpty ? .gray : .black)
                                Spacer()
                                Image(systemName: "chevron.down").foregroundColor(.gray)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1))
                        }

                        // Reflection
                        fieldLabel("Reflection")
                        ZStack(alignment: .topLeading) {
                            if reflection.isEmpty {
                                Text("Write your thoughts...").font(.system(size: 14))
                                    .foregroundColor(.gray.opacity(0.6))
                                    .padding(.horizontal, 14).padding(.vertical, 12)
                            }
                            TextEditor(text: $reflection)
                                .font(.system(size: 14)).frame(minHeight: 80)
                                .scrollContentBackground(.hidden)
                                .padding(.horizontal, 10).padding(.vertical, 8)
                        }
                        .background(RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.gray.opacity(0.3), lineWidth: 1))

                        if existingMeeting != nil {
                            Button(action: { showDeleteAlert = true }) {
                                Text("Delete Meeting")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(accent)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding(.top, 4)
                        }

                        Spacer(minLength: 100.fitH)
                    }
                    .padding(.horizontal, 20).padding(.top, 16)
                }

                Button(action: save) {
                    Text("Save")
                        .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Capsule().fill(canSave ? accent : Color.gray.opacity(0.4)))
                }
                .disabled(!canSave)
                .padding(.horizontal, 20).padding(.bottom, 32)
            }
            .hideKeyboardOnTap()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        ZStack {
                            Circle().fill(accent).frame(width: 28, height: 28)
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                        }
                    }
                }
            }
            .onAppear { populate() }
            .sheet(isPresented: $showColleaguePicker) {
                ColleaguePickerSheet(colleagues: colleagues) { selectedColleague = $0 }
            }
            .sheet(isPresented: $showNewColleague) {
                ColleagueFormView(colleague: nil) { newColleague in
                    modelContext.insert(newColleague)
                    try? modelContext.save()
                    selectedColleague = newColleague
                }
            }
            .alert("Delete this meeting?", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) { deleteMeeting() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text).font(.system(size: 14, weight: .medium)).foregroundColor(.black.opacity(0.8))
    }

    private func populate() {
        guard let m = existingMeeting else { return }
        selectedColleague = m.collegues.first.flatMap { id in
            (try? modelContext.fetch(FetchDescriptor<CollegueModel>()))?.first { $0.id == id }
        }
        date = m.date; topic = m.topic; emotion = m.emotion
        energyBalance = Double(m.energyBalance); reason = m.reason
        reflection = m.reflection ?? ""
    }

    private func save() {
        guard let c = selectedColleague else { return }
        if let m = existingMeeting {
            m.collegues = [c.id]; m.date = date; m.topic = topic
            m.emotion = emotion; m.energyBalance = Int(energyBalance)
            m.reason = reason; m.reflection = reflection.isEmpty ? nil : reflection
        } else {
            let m = MeetingModel(date: date, collegues: [c.id], topic: topic,
                                 emotion: emotion, energyBalance: Int(energyBalance),
                                 reason: reason, reflection: reflection.isEmpty ? nil : reflection)
            modelContext.insert(m)
        }
        try? modelContext.save()
        dismiss()
    }

    private func deleteMeeting() {
        guard let m = existingMeeting else { return }
        modelContext.delete(m); try? modelContext.save(); dismiss()
    }
}

// MARK: - Colleague Picker Sheet
struct ColleaguePickerSheet: View {
    let colleagues: [CollegueModel]
    let onSelect: (CollegueModel) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if colleagues.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "person.badge.plus")
                            .font(.system(size: 44)).foregroundColor(.gray.opacity(0.4))
                        Text("No colleagues yet")
                            .font(.system(size: 17, weight: .semibold))
                        Text("Add a new colleague first")
                            .font(.system(size: 13)).foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(colleagues) { c in
                        Button(action: { onSelect(c); dismiss() }) {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(Color(red: 0.93, green: 0.33, blue: 0.14).opacity(0.8))
                                        .frame(width: 40, height: 40)
                                    if let data = c.photo, let ui = UIImage(data: data) {
                                        Image(uiImage: ui).resizable().scaledToFill()
                                            .frame(width: 40, height: 40).clipShape(Circle())
                                    } else {
                                        Text(String(c.name.prefix(1)))
                                            .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(c.name).font(.system(size: 15, weight: .semibold))
                                    Text(c.jobTitle).font(.system(size: 12)).foregroundColor(.gray)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Select Colleague")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark").foregroundColor(.gray)
                    }
                }
            }
        }
    }
}

// MARK: - Colleague Form (Create / Edit)
struct ColleagueFormView: View {
    let existingColleague: CollegueModel?
    let onSave: ((CollegueModel) -> Void)?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var department = ""
    @State private var jobTitle = ""
    @State private var gender: Gender = .male
    @State private var photoData: Data? = nil
    @State private var pickerItem: PhotosPickerItem? = nil
    @State private var showGenderPicker = false

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)

    var canSave: Bool { !name.trimmingCharacters(in: .whitespaces).isEmpty }

    init(colleague: CollegueModel?, onSave: ((CollegueModel) -> Void)? = nil) {
        self.existingColleague = colleague
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        // Photo
                        HStack {
                            Spacer()
                            PhotosPicker(selection: $pickerItem, matching: .images) {
                                ZStack {
                                    Circle().fill(accent).frame(width: 72, height: 72)
                                    if let data = photoData, let ui = UIImage(data: data) {
                                        Image(uiImage: ui).resizable().scaledToFill()
                                            .frame(width: 72, height: 72).clipShape(Circle())
                                    } else {
                                        Image(systemName: "plus")
                                            .font(.system(size: 24, weight: .bold)).foregroundColor(.white)
                                    }
                                }
                            }
                            Spacer()
                        }
                        .padding(.top, 8)

                        fieldSection("Name") {
                            inputField("Marina Prokhorova", text: $name)
                        }
                        fieldSection("Department") {
                            inputField("Marketing Department", text: $department)
                        }
                        fieldSection("Job title") {
                            inputField("Marketer", text: $jobTitle)
                        }
                        fieldSection("Gender") {
                            Menu {
                                ForEach(Gender.allCases, id: \.self) { g in
                                    Button(g.rawValue.capitalized) { gender = g }
                                }
                            } label: {
                                HStack {
                                    Text(gender.rawValue.capitalized)
                                        .font(.system(size: 15)).foregroundColor(.black)
                                    Spacer()
                                    Image(systemName: "chevron.down").foregroundColor(.gray)
                                }
                                .padding(.horizontal, 14).padding(.vertical, 14)
                                .background(RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1))
                            }
                        }

                        Spacer(minLength: 100.fitH)
                    }
                    .padding(.horizontal, 20).padding(.top, 12)
                }

                Button(action: save) {
                    Text("Save")
                        .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Capsule().fill(canSave ? accent : Color.gray.opacity(0.4)))
                }
                .disabled(!canSave)
                .padding(.horizontal, 20).padding(.bottom, 32)
            }
            .hideKeyboardOnTap()
            .navigationTitle(existingColleague == nil ? "New colleague" : "Edit colleague")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        ZStack {
                            Circle().fill(accent).frame(width: 28, height: 28)
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                        }
                    }
                }
            }
            .onAppear { populate() }
            .onChange(of: pickerItem) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) {
                        photoData = data
                    }
                }
            }
        }
    }

    private func fieldSection<C: View>(_ label: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label).font(.system(size: 14, weight: .medium)).foregroundColor(.black.opacity(0.8))
            content()
        }
    }

    private func inputField(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text)
            .font(.system(size: 15))
            .padding(.horizontal, 14).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 10)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1))
    }

    private func populate() {
        guard let c = existingColleague else { return }
        name = c.name; department = c.department
        jobTitle = c.jobTitle; gender = c.gender; photoData = c.photo
    }

    private func save() {
        if let c = existingColleague {
            c.name = name; c.department = department
            c.jobTitle = jobTitle; c.gender = gender; c.photo = photoData
            try? modelContext.save()
            dismiss()
        } else {
            let c = CollegueModel(name: name, photo: photoData,
                                  department: department, jobTitle: jobTitle, gender: gender)
            if let onSave {
                onSave(c)
                dismiss()
            } else {
                modelContext.insert(c)
                try? modelContext.save()
                dismiss()
            }
        }
    }
}
