import SwiftUI

enum AppTab: CaseIterable {
    case meetings, network, rehearsal, statistics

    var title: String {
        switch self {
        case .meetings:   return "Meetings"
        case .network:    return "Network"
        case .rehearsal:  return "Rehearsal"
        case .statistics: return "Statistics"
        }
    }

    var icon: String {
        switch self {
        case .meetings:   return "play.rectangle"
        case .network:    return "person.2.circle"
        case .rehearsal:  return "pencil"
        case .statistics: return "chart.bar"
        }
    }
}

struct TabBarView: View {
    @State private var selected: AppTab = .meetings

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch selected {
                case .meetings:   MeetingsView()
                case .network:    NetworkView()
                case .rehearsal:  RehearsalView()
                case .statistics: StatisticsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            CustomTabBar(selected: $selected)
        }
        .ignoresSafeArea(edges: .bottom)
    }
}

struct CustomTabBar: View {
    @Binding var selected: AppTab

    private let accent   = Color(red: 0.93, green: 0.33, blue: 0.14)
    private let inactive = Color(red: 0.10, green: 0.10, blue: 0.12)
    private let bg       = Color(red: 0.82, green: 0.88, blue: 0.98)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                tabItem(tab)
            }
        }
        .padding(.top, 14)
        .padding(.bottom, 28)
        .background(
            bg
        )
    }

    private func tabItem(_ tab: AppTab) -> some View {
        let isSelected = selected == tab

        return Button(action: { selected = tab }) {
            VStack(spacing: 5) {
                Image(systemName: tab.icon)
                    .font(.system(size: 24, weight: .regular))
                    .foregroundColor(isSelected ? accent : inactive)
                Text(tab.title)
                    .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? accent : inactive)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

struct Mock: View {
    var body: some View {
        VStack {}
    }
}
