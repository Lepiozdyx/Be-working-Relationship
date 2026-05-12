import SwiftUI
import SwiftData

struct StatisticsView: View {
    @Query private var meetings: [MeetingModel]
    @Query private var colleagues: [CollegueModel]

    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let negative = Color(red: 0.38, green: 0.28, blue: 0.24)

    var totalThisMonth: Int {
        let cal = Calendar.current
        let now = Date()
        return meetings.filter {
            let c = cal.dateComponents([.year, .month], from: $0.date)
            let n = cal.dateComponents([.year, .month], from: now)
            return c.year == n.year && c.month == n.month
        }.count
    }

    var positiveEmotions: Set<Emotion> { [.joy, .respect, .understanding] }

    var positiveCount: Int { meetings.filter { positiveEmotions.contains($0.emotion) }.count }
    var negativeCount: Int { meetings.filter { !positiveEmotions.contains($0.emotion) }.count }
    var totalCount: Int { meetings.count }

    var positivePct: Int { totalCount > 0 ? positiveCount * 100 / totalCount : 0 }
    var negativePct: Int { totalCount > 0 ? 100 - positivePct : 0 }

    var weeklyEnergy: [(label: String, value: Double)] {
        let cal = Calendar.current
        let now = Date()
        return (0..<4).reversed().map { w in
            guard let weekStart = cal.date(byAdding: .weekOfYear, value: -w, to: now) else {
                return ("week\(4-w)", 0)
            }
            let weekMeetings = meetings.filter {
                let diff = cal.dateComponents([.weekOfYear], from: $0.date, to: weekStart)
                return (diff.weekOfYear ?? 0) == 0
            }
            let energy = weekMeetings.map { Double($0.energyBalance) }.reduce(0, +)
            return ("week\(4-w)", energy)
        }
    }

    var mostEnergyDraining: CollegueModel? {
        colleagues.min { a, b in
            let ea = meetings.filter { $0.collegues.contains(a.id) }.map(\.energyBalance).reduce(0, +)
            let eb = meetings.filter { $0.collegues.contains(b.id) }.map(\.energyBalance).reduce(0, +)
            return ea < eb
        }
    }

    var mostEnergizing: CollegueModel? {
        colleagues.max { a, b in
            let ea = meetings.filter { $0.collegues.contains(a.id) }.map(\.energyBalance).reduce(0, +)
            let eb = meetings.filter { $0.collegues.contains(b.id) }.map(\.energyBalance).reduce(0, +)
            return ea < eb
        }
    }

    func lastEmotion(for colleague: CollegueModel) -> String {
        meetings
            .filter { $0.collegues.contains(colleague.id) }
            .sorted { $0.date > $1.date }
            .first?.emotion.emoji ?? "👤"
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    // Energy by week
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Energy by week")
                            .font(.system(size: 18, weight: .bold))
                            .frame(maxWidth: .infinity, alignment: .center)
                        Text("Shows whether the energy resource is growing or falling")
                            .font(.system(size: 13)).foregroundColor(.gray)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .multilineTextAlignment(.center)

                        EnergyLineChart(data: weeklyEnergy)
                            .frame(height: 200)
                            .padding(.top, 8)
                    }
                    .padding(.horizontal, 20)

                    // Distribution of emotions
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Distribution of emotions")
                            .font(.system(size: 18, weight: .bold))
                            .frame(maxWidth: .infinity, alignment: .center)
                        Text("Percentage of positive vs. negative encounters")
                            .font(.system(size: 13)).foregroundColor(.gray)
                            .frame(maxWidth: .infinity, alignment: .center)

                        VStack(spacing: 16) {
                            EmotionDonut(positivePct: positivePct, negativePct: negativePct,
                                         accent: accent, negative: negative)
                                .frame(height: 220)

                            HStack(spacing: 20) {
                                HStack(spacing: 6) {
                                    Circle().fill(accent).frame(width: 10, height: 10)
                                    Text("Positive").font(.system(size: 13))
                                }
                                HStack(spacing: 6) {
                                    Circle().fill(negative).frame(width: 10, height: 10)
                                    Text("Negative").font(.system(size: 13))
                                }
                                Spacer()
                            }
                            .padding(.leading, 16)
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 16)
                            .fill(Color.white)
                            .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2))
                    }
                    .padding(.horizontal, 20)

                    // Stat cards
                    VStack(spacing: 12) {
                        statCard {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Total meetings per month")
                                    .font(.system(size: 13)).foregroundColor(.gray)
                                Text("\(totalThisMonth)")
                                    .font(.system(size: 44, weight: .heavy)).foregroundColor(.black)
                                    .frame(maxWidth: .infinity, alignment: .trailing)
                            }
                        }

                        if let draining = mostEnergyDraining {
                            statCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("The most energy-intensive colleague:")
                                            .font(.system(size: 13)).foregroundColor(.gray)
                                        Text(draining.name)
                                            .font(.system(size: 16, weight: .bold))
                                    }
                                    Spacer()
                                    colleagueAvatar(draining, bgColor: accent.opacity(0.85))
                                }
                            }
                        }

                        if let energizing = mostEnergizing {
                            statCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("The most energizing colleague:")
                                            .font(.system(size: 13)).foregroundColor(.gray)
                                        Text(energizing.name)
                                            .font(.system(size: 16, weight: .bold))
                                    }
                                    Spacer()
                                    colleagueAvatar(energizing, bgColor: Color(red: 0.30, green: 0.58, blue: 0.40).opacity(0.85))
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer(minLength: 100.fitH)
                }
                .padding(.top, 16)
            }
            .background(Color(red: 0.97, green: 0.97, blue: 0.99).ignoresSafeArea())
            .navigationTitle("Statistics")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func statCard<C: View>(@ViewBuilder content: () -> C) -> some View {
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2))
    }

    private func colleagueAvatar(_ c: CollegueModel, bgColor: Color) -> some View {
        ZStack {
            Circle().fill(bgColor).frame(width: 52, height: 52)
            if let data = c.photo, let ui = UIImage(data: data) {
                Image(uiImage: ui).resizable().scaledToFill()
                    .frame(width: 52, height: 52).clipShape(Circle())
            } else {
                Text(lastEmotion(for: c)).font(.system(size: 26))
            }
        }
    }
}

// MARK: - Energy Line Chart
struct EnergyLineChart: View {
    let data: [(label: String, value: Double)]
    private let accent = Color(red: 0.93, green: 0.33, blue: 0.14)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height - 24
            let labelW: CGFloat = 30
            let chartW = w - labelW
            let yLabels: [Int] = [5, 2, 0, -2, -5]

            ZStack(alignment: .topLeading) {
                ForEach(yLabels, id: \.self) { val in
                    let y = h / 2 - CGFloat(val) / 5.0 * (h / 2)
                    Group {
                        Text(val > 0 ? "+\(val)" : "\(val)")
                            .font(.system(size: 9)).foregroundColor(.gray)
                            .frame(width: labelW - 4, alignment: .trailing)
                            .offset(x: 0, y: y - 6)
                        Path { p in
                            p.move(to: CGPoint(x: labelW, y: y))
                            p.addLine(to: CGPoint(x: w, y: y))
                        }
                        .stroke(Color.gray.opacity(0.25),
                                style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    }
                }

                if data.count >= 2 {
                    let pts = points(w: chartW, h: h, offsetX: labelW)
                    Path { p in
                        p.move(to: pts[0])
                        for i in 1..<pts.count {
                            let c1 = CGPoint(x: (pts[i-1].x + pts[i].x)/2, y: pts[i-1].y)
                            let c2 = CGPoint(x: (pts[i-1].x + pts[i].x)/2, y: pts[i].y)
                            p.addCurve(to: pts[i], control1: c1, control2: c2)
                        }
                    }
                    .stroke(accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                }

                ForEach(Array(data.enumerated()), id: \.offset) { i, item in
                    let step = data.count > 1 ? chartW / CGFloat(data.count - 1) : chartW / 2
                    let x = labelW + CGFloat(i) * step
                    Text(item.label)
                        .font(.system(size: 9)).foregroundColor(.gray)
                        .position(x: x, y: h + 12)
                }
            }
        }
    }

    private func points(w: CGFloat, h: CGFloat, offsetX: CGFloat) -> [CGPoint] {
        guard !data.isEmpty else { return [] }
        let step = data.count > 1 ? w / CGFloat(data.count - 1) : w / 2
        return data.enumerated().map { i, item in
            CGPoint(x: offsetX + CGFloat(i) * step,
                    y: h / 2 - item.value / 5.0 * Double(h / 2))
        }
    }
}

// MARK: - Emotion Donut
struct EmotionDonut: View {
    let positivePct: Int
    let negativePct: Int
    let accent: Color
    let negative: Color

    var body: some View {
        GeometryReader { geo in
            let cx = geo.size.width / 2
            let cy = geo.size.height / 2
            let r = min(cx, cy) * 0.72
            let thickness: CGFloat = 44
            let posFrac = Double(positivePct) / 100.0
            let negFrac = Double(negativePct) / 100.0
            let posEnd = -Double.pi / 2 + posFrac * 2 * Double.pi
            let negEnd = posEnd + negFrac * 2 * Double.pi

            ZStack {
                if positivePct > 0 {
                    Path { p in
                        p.addArc(center: CGPoint(x: cx, y: cy), radius: r,
                                 startAngle: .radians(-Double.pi / 2),
                                 endAngle: .radians(posEnd), clockwise: false)
                    }
                    .stroke(accent, style: StrokeStyle(lineWidth: thickness, lineCap: .butt))
                }

                if negativePct > 0 {
                    Path { p in
                        p.addArc(center: CGPoint(x: cx, y: cy), radius: r,
                                 startAngle: .radians(posEnd),
                                 endAngle: .radians(negEnd), clockwise: false)
                    }
                    .stroke(negative, style: StrokeStyle(lineWidth: thickness, lineCap: .butt))
                }

                if positivePct == 0 && negativePct == 0 {
                    Circle()
                        .stroke(Color.gray.opacity(0.2), lineWidth: thickness)
                        .frame(width: r * 2, height: r * 2)
                        .position(x: cx, y: cy)
                }

                if positivePct > 0 {
                    let midAngle = -Double.pi / 2 + posFrac * Double.pi
                    let lx = cx + (r + thickness * 0.8) * CGFloat(cos(midAngle))
                    let ly = cy + (r + thickness * 0.8) * CGFloat(sin(midAngle))
                    Text("\(positivePct)%")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                        .position(x: lx, y: ly)
                }

                if negativePct > 0 {
                    let midAngle = posEnd + negFrac * Double.pi
                    let lx = cx + (r + thickness * 0.8) * CGFloat(cos(midAngle))
                    let ly = cy + (r + thickness * 0.8) * CGFloat(sin(midAngle))
                    Text("\(negativePct)%")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.black)
                        .position(x: lx, y: ly)
                }
            }
        }
    }
}
