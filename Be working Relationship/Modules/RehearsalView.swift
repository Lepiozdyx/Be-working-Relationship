import SwiftUI
import SwiftData

// MARK: - Rehearsal List
struct RehearsalView: View {
    @Query(sort: \RehearsalModel.createdAt, order: .reverse) private var rehearsals: [RehearsalModel]
    @Query private var colleagues: [CollegueModel]
    @State private var showNew = false
    @State private var selected: RehearsalModel? = nil

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)

    func colleague(for r: RehearsalModel) -> CollegueModel? {
        colleagues.first { $0.id == r.colleagueID }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                if rehearsals.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "pencil.and.outline")
                            .font(.system(size: 48)).foregroundColor(accent.opacity(0.4))
                        Text("No rehearsals yet")
                            .font(.system(size: 18, weight: .semibold)).foregroundColor(.black.opacity(0.6))
                        Text("Tap + to prepare for a difficult conversation")
                            .font(.system(size: 14)).foregroundColor(.gray)
                            .multilineTextAlignment(.center).padding(.horizontal, 40)
                    }
                } else {
                    List {
                        ForEach(rehearsals) { r in
                            Button(action: { selected = r }) {
                                RehearsalRow(rehearsal: r, colleague: colleague(for: r))
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .navigationTitle("Rehearsal")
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
        .sheet(isPresented: $showNew) { RehearsalFormView(rehearsal: nil) }
        .sheet(item: $selected) { r in RehearsalFormView(rehearsal: r) }
    }
}

// MARK: - Rehearsal Row
struct RehearsalRow: View {
    let rehearsal: RehearsalModel
    let colleague: CollegueModel?

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.35, green: 0.60, blue: 0.45).opacity(0.85))
                    .frame(width: 56, height: 56)
                if let data = colleague?.photo, let ui = UIImage(data: data) {
                    Image(uiImage: ui).resizable().scaledToFill()
                        .frame(width: 56, height: 56).clipShape(Circle())
                } else {
                    Text(rehearsal.isReady ? "💪" : "✍️")
                        .font(.system(size: 26))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(colleague?.name ?? "Unknown colleague")
                    .font(.system(size: 15, weight: .semibold)).foregroundColor(.black)
                Text(rehearsal.purpose.isEmpty ? "No purpose set" : rehearsal.purpose)
                    .font(.system(size: 13)).foregroundColor(.gray)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Color.white)
        .cornerRadius(12)
    }
}

// MARK: - Rehearsal Form
struct RehearsalFormView: View {
    let existingRehearsal: RehearsalModel?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var colleagues: [CollegueModel]

    @State private var selectedColleague: CollegueModel? = nil
    @State private var purpose = ""
    @State private var problem = ""
    @State private var impact = ""
    @State private var solution = ""
    @State private var showColleaguePicker = false
    @State private var timerSeconds: Int = 300
    @State private var timerRunning = false
    @State private var timer: Timer? = nil
    @State private var showDeleteAlert = false

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let fieldBorder = Color(red: 0.93, green: 0.33, blue: 0.14).opacity(0.5)

    var canSave: Bool { selectedColleague != nil }
    var isEditing: Bool { existingRehearsal != nil }

    init(rehearsal: RehearsalModel?) {
        self.existingRehearsal = rehearsal
    }

    var timerLabel: String {
        let h = timerSeconds / 3600
        let m = (timerSeconds % 3600) / 60
        let s = timerSeconds % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {

                        // Colleague
                        fieldLabel("Choose a colleague")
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
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1))
                        }
                        .buttonStyle(.plain)

                        // Purpose
                        fieldLabel("Purpose of the meeting")
                        textField("Give Anna feedback on the presentation", text: $purpose, highlighted: true)

                        // Structure header
                        Text("Structure")
                            .font(.system(size: 17, weight: .bold))
                            .frame(maxWidth: .infinity, alignment: .center)

                        // Problem
                        fieldLabel("What's the problem?")
                        textArea("Facts, no judgment...", text: $problem)

                        // Impact
                        fieldLabel("How does it affect work?")
                        textArea("Consequences for the team/project...", text: $impact)

                        // Solution
                        fieldLabel("What solution should I propose?")
                        textArea("Concrete steps...", text: $solution)

                        // Timer
                        VStack(spacing: 10) {
                            Text(timerLabel)
                                .font(.system(size: 36, weight: .semibold, design: .monospaced))
                                .foregroundColor(.black)
                                .frame(maxWidth: .infinity, alignment: .center)

                            HStack {
                                Text("Practice out loud for 5 minutes")
                                    .font(.system(size: 14)).foregroundColor(.black)
                                Spacer()
                                Button(action: toggleTimer) {
                                    Image(systemName: timerRunning ? "pause.fill" : "play.fill")
                                        .font(.system(size: 20)).foregroundColor(.black)
                                }
                            }
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 14)
                            .fill(Color.white)
                            .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 2))

                        if isEditing {
                            Button(action: { showDeleteAlert = true }) {
                                Text("Delete Rehearsal")
                                    .font(.system(size: 15, weight: .semibold)).foregroundColor(accent)
                                    .frame(maxWidth: .infinity, alignment: .center)
                            }
                        }

                        Spacer(minLength: 140.fitH)
                    }
                    .padding(.horizontal, 20).padding(.top, 16)
                }

                // Buttons
                VStack(spacing: 10) {
                    Button(action: { save(ready: true) }) {
                        Text("Ready")
                            .font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(Capsule().fill(canSave ? accent : Color.gray.opacity(0.4)))
                    }
                    .disabled(!canSave)

                    Button(action: { save(ready: false) }) {
                        Text("Not ready")
                            .font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                            .frame(maxWidth: .infinity).padding(.vertical, 16)
                            .background(Capsule().fill(Color(red: 0.35, green: 0.25, blue: 0.22)))
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 32)
            }
            .hideKeyboardOnTap()
            .navigationTitle("Rehearsal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { stopTimer(); dismiss() }) {
                        ZStack {
                            Circle().fill(accent).frame(width: 28, height: 28)
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                        }
                    }
                }
            }
            .onAppear { populate() }
            .onDisappear { stopTimer() }
            .sheet(isPresented: $showColleaguePicker) {
                ColleaguePickerSheet(colleagues: colleagues) { selectedColleague = $0 }
            }
            .alert("Delete this rehearsal?", isPresented: $showDeleteAlert) {
                Button("Delete", role: .destructive) { deleteRehearsal() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text).font(.system(size: 14, weight: .medium)).foregroundColor(.black.opacity(0.8))
    }

    private func textField(_ placeholder: String, text: Binding<String>, highlighted: Bool = false) -> some View {
        TextField(placeholder, text: text)
            .font(.system(size: 15))
            .padding(.horizontal, 14).padding(.vertical, 14)
            .background(RoundedRectangle(cornerRadius: 10)
                .stroke(highlighted ? fieldBorder : Color.gray.opacity(0.3), lineWidth: 1))
    }

    private func textArea(_ placeholder: String, text: Binding<String>) -> some View {
        ZStack(alignment: .topLeading) {
            if text.wrappedValue.isEmpty {
                Text(placeholder).font(.system(size: 14))
                    .foregroundColor(.gray.opacity(0.6))
                    .padding(.horizontal, 14).padding(.vertical, 12)
            }
            TextEditor(text: text)
                .font(.system(size: 14)).frame(minHeight: 80)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, 10).padding(.vertical, 8)
        }
        .background(RoundedRectangle(cornerRadius: 10)
            .stroke(fieldBorder, lineWidth: 1))
    }

    private func toggleTimer() {
        if timerRunning {
            stopTimer()
        } else {
            timerRunning = true
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                if timerSeconds > 0 { timerSeconds -= 1 }
                else { stopTimer() }
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate(); timer = nil; timerRunning = false
    }

    private func populate() {
        guard let r = existingRehearsal else { return }
        selectedColleague = colleagues.first { $0.id == r.colleagueID }
        purpose = r.purpose; problem = r.problem
        impact = r.impact; solution = r.solution
    }

    private func save(ready: Bool) {
        guard let c = selectedColleague else { return }
        stopTimer()
        if let r = existingRehearsal {
            r.colleagueID = c.id; r.purpose = purpose
            r.problem = problem; r.impact = impact
            r.solution = solution; r.isReady = ready
        } else {
            let r = RehearsalModel(colleagueID: c.id, purpose: purpose,
                                   problem: problem, impact: impact,
                                   solution: solution, isReady: ready)
            modelContext.insert(r)
        }
        try? modelContext.save()
        dismiss()
    }

    private func deleteRehearsal() {
        guard let r = existingRehearsal else { return }
        stopTimer()
        modelContext.delete(r); try? modelContext.save(); dismiss()
    }
}
