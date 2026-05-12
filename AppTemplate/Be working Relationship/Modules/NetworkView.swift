import SwiftUI
import SwiftData

// MARK: - Network (Colleagues List)
struct NetworkView: View {
    @Query(sort: \CollegueModel.name) private var colleagues: [CollegueModel]
    @Query private var meetings: [MeetingModel]
    @Environment(\.modelContext) private var modelContext

    @State private var showNew = false
    @State private var selectedColleague: CollegueModel? = nil
    @State private var colleagueToEdit: CollegueModel? = nil

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let df: DateFormatter = {
        let f = DateFormatter(); f.dateStyle = .medium; return f
    }()

    func lastMeeting(for colleague: CollegueModel) -> MeetingModel? {
        meetings
            .filter { $0.collegues.contains(colleague.id) }
            .sorted { $0.date > $1.date }
            .first
    }

    func totalEnergy(for colleague: CollegueModel) -> Int {
        meetings
            .filter { $0.collegues.contains(colleague.id) }
            .map(\.energyBalance)
            .reduce(0, +)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                if colleagues.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "person.3")
                            .font(.system(size: 48)).foregroundColor(accent.opacity(0.4))
                        Text("No colleagues yet")
                            .font(.system(size: 18, weight: .semibold)).foregroundColor(.black.opacity(0.6))
                        Text("Tap + to add your first colleague")
                            .font(.system(size: 14)).foregroundColor(.gray)
                    }
                } else {
                    List {
                        ForEach(colleagues) { colleague in
                            Button(action: { selectedColleague = colleague }) {
                                ColleagueRow(
                                    colleague: colleague,
                                    lastMeeting: lastMeeting(for: colleague),
                                    totalEnergy: totalEnergy(for: colleague),
                                    df: df
                                )
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    modelContext.delete(colleague)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                                Button {
                                    colleagueToEdit = colleague
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.yellow)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .background(Color.clear)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("List of colleagues")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showNew = true }) {
                        ZStack {
                            Circle().fill(accent).frame(width: 32, height: 32)
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showNew) { ColleagueFormView(colleague: nil) }
        .sheet(item: $colleagueToEdit) { c in ColleagueFormView(colleague: c) }
        .sheet(item: $selectedColleague) { c in
            ColleagueDetailView(colleague: c)
        }
    }
}

// MARK: - Colleague Row
struct ColleagueRow: View {
    let colleague: CollegueModel
    let lastMeeting: MeetingModel?
    let totalEnergy: Int
    let df: DateFormatter

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)

    var energyColor: Color {
        totalEnergy > 0 ? Color(red: 0.30, green: 0.72, blue: 0.35) :
        totalEnergy < 0 ? accent : Color.gray
    }

    var energyLabel: String {
        totalEnergy > 0 ? "+\(totalEnergy)" :
        totalEnergy < 0 ? "\(totalEnergy)" : "0"
    }

    var lastMeetingLabel: String {
        guard let m = lastMeeting else { return "Last meeting: -" }
        return "Last meeting: \(df.string(from: m.date))"
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(totalEnergy >= 0
                        ? Color(red: 0.30, green: 0.60, blue: 0.35).opacity(0.8)
                        : accent.opacity(0.85))
                    .frame(width: 56, height: 56)
                if let data = colleague.photo, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                        .frame(width: 56, height: 56).clipShape(Circle())
                } else {
                    Text(lastMeeting?.emotion.emoji ?? "👤")
                        .font(.system(size: 26))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(colleague.name)
                        .font(.system(size: 15, weight: .semibold)).foregroundColor(.black)
                    Spacer()
                    Text(colleague.gender.rawValue.capitalized)
                        .font(.system(size: 12)).foregroundColor(accent)
                }
                Text("\(colleague.department), \(colleague.jobTitle)")
                    .font(.system(size: 12)).foregroundColor(.gray)
                HStack {
                    Text(lastMeetingLabel)
                        .font(.system(size: 12)).foregroundColor(.gray)
                    Spacer()
                    Text(energyLabel)
                        .font(.system(size: 13, weight: .bold)).foregroundColor(.white)
                        .padding(.horizontal, 12).padding(.vertical, 4)
                        .background(Capsule().fill(energyColor))
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Color.white)
        .cornerRadius(12)
        .padding(.horizontal, 16).padding(.vertical, 4)
    }
}

// MARK: - Colleague Detail
struct ColleagueDetailView: View {
    @Bindable var colleague: CollegueModel
    @Query private var allMeetings: [MeetingModel]
    @Environment(\.dismiss) private var dismiss
    @State private var showNewMeeting = false
    @State private var selectedMeeting: MeetingModel? = nil

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let df: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "dd.MM.yyyy"; return f
    }()
    private let axisDF: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "dd"; return f
    }()

    var meetings: [MeetingModel] {
        allMeetings
            .filter { $0.collegues.contains(colleague.id) }
            .sorted { $0.date < $1.date }
    }

    var totalEnergy: Int { meetings.map(\.energyBalance).reduce(0, +) }

    var energyColor: Color {
        totalEnergy > 0 ? Color(red: 0.30, green: 0.72, blue: 0.35) :
        totalEnergy < 0 ? accent : .gray
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Avatar + gender + energy
                        VStack(spacing: 10) {
                            ZStack {
                                Circle().fill(accent.opacity(0.85)).frame(width: 90, height: 90)
                                if let data = colleague.photo, let ui = UIImage(data: data) {
                                    Image(uiImage: ui).resizable().scaledToFill()
                                        .frame(width: 90, height: 90).clipShape(Circle())
                                } else {
                                    Text(meetings.last?.emotion.emoji ?? "👤")
                                        .font(.system(size: 44))
                                }
                            }
                            Text(colleague.gender.rawValue.capitalized)
                                .font(.system(size: 14)).foregroundColor(accent)

                            Text(totalEnergy > 0 ? "+\(totalEnergy)" : "\(totalEnergy)")
                                .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 10).fill(energyColor))
                                .padding(.horizontal, 60)
                        }
                        .padding(.top, 8)

                        // Info
                        VStack(alignment: .leading, spacing: 4) {
                            Text(colleague.name)
                                .font(.system(size: 17, weight: .bold))
                            Text("\(colleague.department), \(colleague.jobTitle)")
                                .font(.system(size: 13)).foregroundColor(.gray)
                            Text("Last meeting: \(meetings.last.map { df.string(from: $0.date) } ?? "-")")
                                .font(.system(size: 13)).foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)

                        // Meeting history
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Meeting history")
                                .font(.system(size: 17, weight: .semibold))
                                .frame(maxWidth: .infinity, alignment: .center)

                            if meetings.isEmpty {
                                Text("No meetings with this colleague yet")
                                    .font(.system(size: 14)).foregroundColor(.gray)
                                    .frame(maxWidth: .infinity, alignment: .center)
                                    .padding(.vertical, 12)
                            } else {
                                VStack(spacing: 0) {
                                    ForEach(meetings.reversed()) { m in
                                        Button(action: { selectedMeeting = m }) {
                                            MeetingRow(
                                                meeting: m,
                                                colleague: colleague,
                                                colleagueName: colleague.name,
                                                df: df
                                            )
                                        }
                                        .buttonStyle(.plain)
                                        Divider().padding(.leading, 80)
                                    }
                                }
                                .background(Color.white).cornerRadius(12)
                            }

                            HStack {
                                Spacer()
                                Button(action: { showNewMeeting = true }) {
                                    Text("+ Add a meeting")
                                        .font(.system(size: 13, weight: .semibold)).foregroundColor(.white)
                                        .padding(.horizontal, 18).padding(.vertical, 9)
                                        .background(Capsule().fill(accent))
                                }
                            }
                        }
                        .padding(.horizontal, 20)

                        // Relationship dynamics chart
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Relationship dynamics")
                                .font(.system(size: 17, weight: .semibold))
                                .frame(maxWidth: .infinity, alignment: .center)

                            RelationshipChart(meetings: meetings)
                                .frame(height: 180)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)

                        Spacer(minLength: 100.fitH)
                    }
                }
            }
            .navigationTitle(colleague.name)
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
            .sheet(isPresented: $showNewMeeting) {
                MeetingFormViewWithPreselected(preselectedColleague: colleague)
            }
            .sheet(item: $selectedMeeting) { m in MeetingFormView(meeting: m) }
        }
    }
}

// MARK: - Meeting form with preselected colleague
struct MeetingFormViewWithPreselected: View {
    let preselectedColleague: CollegueModel
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var date = Date()
    @State private var topic = ""
    @State private var emotion: Emotion = .joy
    @State private var energyBalance: Double = 0
    @State private var reason = ""
    @State private var reflection = ""

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let fieldBorder = Color(red: 0.93, green: 0.33, blue: 0.14).opacity(0.4)
    private let fieldBg = Color(red: 0.16, green: 0.14, blue: 0.13)
    private let reasons = ["Endless dispute", "Deadline pressure", "Misunderstanding", "Project discussion", "Feedback", "Planning"]

    var canSave: Bool { !topic.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        fieldLabel("Colleague")
                        HStack {
                            Text(preselectedColleague.name)
                                .font(.system(size: 15)).foregroundColor(.black)
                            Spacer()
                        }
                        .padding(.horizontal, 14).padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .stroke(fieldBorder, lineWidth: 1))

                        fieldLabel("Date")
                        DatePicker("", selection: $date, displayedComponents: .date)
                            .datePickerStyle(.compact).labelsHidden()
                            .padding(.horizontal, 14).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1))

                        fieldLabel("Topic")
                        TextField("Topic...", text: $topic)
                            .padding(.horizontal, 14).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .stroke(topic.isEmpty ? Color.gray.opacity(0.3) : accent, lineWidth: 1))

                        fieldLabel("Choose an emotion")
                        HStack(spacing: 0) {
                            ForEach(Emotion.allCases, id: \.self) { e in
                                Button(action: { emotion = e }) {
                                    VStack(spacing: 4) {
                                        Text(e.emoji).font(.system(size: 28))
                                            .padding(6)
                                            .background(emotion == e ? accent.opacity(0.2) : Color.clear)
                                            .cornerRadius(10)
                                        Text(e.label).font(.system(size: 9))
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

                        fieldLabel("Energy balance")
                        VStack(spacing: 6) {
                            HStack {
                                Spacer()
                                Text("\(Int(energyBalance))")
                                    .font(.system(size: 14, weight: .bold)).foregroundColor(accent)
                            }
                            Slider(value: $energyBalance, in: -5...5, step: 1).accentColor(accent)
                            HStack {
                                Text("-5").font(.system(size: 12)).foregroundColor(.gray)
                                Spacer()
                                Text("+5").font(.system(size: 12)).foregroundColor(.gray)
                            }
                        }
                        .padding(.horizontal, 14).padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1))

                        fieldLabel("Reason")
                        Menu {
                            ForEach(reasons, id: \.self) { r in Button(r) { reason = r } }
                        } label: {
                            HStack {
                                Text(reason.isEmpty ? "Select reason" : reason)
                                    .font(.system(size: 15))
                                    .foregroundColor(reason.isEmpty ? .gray : .black)
                                Spacer()
                                Image(systemName: "chevron.down").foregroundColor(.gray)
                            }
                            .padding(.horizontal, 14).padding(.vertical, 14)
                            .background(RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1))
                        }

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
            .navigationTitle("New Meeting")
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
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text).font(.system(size: 14, weight: .medium)).foregroundColor(.black.opacity(0.8))
    }

    private func save() {
        let m = MeetingModel(date: date, collegues: [preselectedColleague.id],
                             topic: topic, emotion: emotion,
                             energyBalance: Int(energyBalance),
                             reason: reason,
                             reflection: reflection.isEmpty ? nil : reflection)
        modelContext.insert(m)
        try? modelContext.save()
        dismiss()
    }
}

// MARK: - Relationship Chart
struct RelationshipChart: View {
    let meetings: [MeetingModel]
    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let axisDF: DateFormatter = {
        let f = DateFormatter(); f.dateFormat = "dd"; return f
    }()

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let chartH = h - 24
            let yLabels: [Int] = [5, 2, 0, -2, -5]

            ZStack(alignment: .topLeading) {
                ForEach(yLabels, id: \.self) { val in
                    let y = chartH / 2 - CGFloat(val) / 5.0 * (chartH / 2)
                    Group {
                        Text(val > 0 ? "+\(val)" : "\(val)")
                            .font(.system(size: 9)).foregroundColor(.gray)
                            .frame(width: 22, alignment: .trailing)
                            .offset(x: 0, y: y - 6)
                        Path { p in
                            p.move(to: CGPoint(x: 26, y: y))
                            p.addLine(to: CGPoint(x: w, y: y))
                        }
                        .stroke(Color.gray.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    }
                }

                if meetings.count >= 2 {
                    let points = chartPoints(w: w - 26, h: chartH, offsetX: 26)
                    Path { p in
                        guard !points.isEmpty else { return }
                        p.move(to: points[0])
                        for i in 1..<points.count {
                            let c1 = CGPoint(x: (points[i-1].x + points[i].x)/2, y: points[i-1].y)
                            let c2 = CGPoint(x: (points[i-1].x + points[i].x)/2, y: points[i].y)
                            p.addCurve(to: points[i], control1: c1, control2: c2)
                        }
                    }
                    .stroke(accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                }

                if !meetings.isEmpty {
                    let points = chartPoints(w: w - 26, h: chartH, offsetX: 26)
                    ForEach(Array(meetings.enumerated()), id: \.offset) { i, m in
                        if i < points.count {
                            Text(axisDF.string(from: m.date))
                                .font(.system(size: 8)).foregroundColor(.gray)
                                .position(x: points[i].x, y: chartH + 10)
                        }
                    }
                }
            }
        }
    }

    private func chartPoints(w: CGFloat, h: CGFloat, offsetX: CGFloat) -> [CGPoint] {
        guard !meetings.isEmpty else { return [] }
        let step = meetings.count > 1 ? w / CGFloat(meetings.count - 1) : w / 2
        return meetings.enumerated().map { i, m in
            let x = offsetX + CGFloat(i) * step
            let y = h / 2 - CGFloat(m.energyBalance) / 5.0 * (h / 2)
            return CGPoint(x: x, y: y)
        }
    }
}
