import SwiftUI

private enum AppTab: CaseIterable, Identifiable {
    case home
    case abi
    case calendar
    case more

    var id: Self { self }
}

struct MainTabView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedTab: AppTab = .home

    private var visibleTabs: [AppTab] {
        if appState.isAbiturMode { return AppTab.allCases }
        if appState.showsRealschuleFinalExamsTab { return [.home, .abi, .calendar, .more] }
        return [.home, .calendar, .more]
    }

    var body: some View {
        Group {
            if ResponsiveLayout.isPad {
                iPadLayout
            } else {
                iPhoneLayout
            }
        }
        .background(AppTheme.screenBackground.ignoresSafeArea())
        .overlay {
            if appState.isLoadingArchivedYear {
                ZStack {
                    Color.black.opacity(0.35).ignoresSafeArea()
                    ProgressView(appState.loc("schoolYear.loadingArchive"))
                        .tint(AppTheme.accent)
                        .foregroundStyle(AppTheme.primaryText)
                }
            }
        }
        .onChange(of: appState.isAbiturMode) { _, isAbitur in
            if !isAbitur, !appState.showsRealschuleFinalExamsTab, selectedTab == .abi {
                selectedTab = .home
            }
        }
        .onChange(of: appState.showsRealschuleFinalExamsTab) { _, shows in
            if !shows, !appState.isAbiturMode, selectedTab == .abi {
                selectedTab = .home
            }
        }
    }

    private var iPadLayout: some View {
        VStack(spacing: 0) {
            if appState.isViewingArchivedYear {
                ArchivedYearBanner()
            }
            tabContent
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            GradeAimBottomNavigation(selection: $selectedTab, visibleTabs: visibleTabs)
        }
    }

    private var iPhoneLayout: some View {
        VStack(spacing: 0) {
            if appState.isViewingArchivedYear {
                ArchivedYearBanner()
            }
            TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label(appState.loc("tab.home"), systemImage: "house.fill") }
                .tag(AppTab.home)

            if appState.isAbiturMode {
                AbiView()
                    .tabItem { Label(appState.loc("tab.abi"), systemImage: "graduationcap.fill") }
                    .tag(AppTab.abi)
            } else if appState.showsRealschuleFinalExamsTab {
                RealschuleExamsView()
                    .tabItem { Label(appState.loc("realschule.exams.tab"), systemImage: "doc.text.fill") }
                    .tag(AppTab.abi)
            }

            SchoolCalendarView()
                .tabItem { Label(appState.loc("tab.calendar"), systemImage: "calendar") }
                .tag(AppTab.calendar)

            MoreView()
                .tabItem { Label(appState.loc("tab.more"), systemImage: "ellipsis.circle.fill") }
                .tag(AppTab.more)
            }
            .tint(AppTheme.accent)
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .home:
            HomeView()
        case .abi:
            if appState.isAbiturMode {
                AbiView()
            } else if appState.showsRealschuleFinalExamsTab {
                RealschuleExamsView()
            } else {
                HomeView()
            }
        case .calendar:
            SchoolCalendarView()
        case .more:
            MoreView()
        }
    }
}

private struct GradeAimBottomNavigation: View {
    @Environment(AppState.self) private var appState
    @Binding var selection: AppTab
    let visibleTabs: [AppTab]

    private let barHeight: CGFloat = 40
    private let boxBorderWidth: CGFloat = 1
    private let boxBorderColor = Color.black

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(visibleTabs.enumerated()), id: \.element.id) { index, tab in
                if index > 0 {
                    Rectangle()
                        .fill(boxBorderColor)
                        .frame(width: boxBorderWidth)
                }
                tabBox(tab)
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .frame(height: barHeight)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(boxBorderColor)
                .frame(height: boxBorderWidth)
        }
        .background(AppTheme.screenBackground)
        .background(AppTheme.screenBackground.ignoresSafeArea(edges: .bottom))
    }

    private func tabBox(_ tab: AppTab) -> some View {
        let isSelected = selection == tab

        return Button {
            selection = tab
        } label: {
            Text(tabTitle(tab))
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
                .padding(.horizontal, 6)
                .foregroundStyle(isSelected ? AppTheme.primaryText : AppTheme.secondaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    isSelected
                        ? Color(hex: "#3A3A3C") ?? Color.white.opacity(0.14)
                        : Color(hex: "#1C1C1E") ?? AppTheme.cardBackground
                )
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }

    private func tabTitle(_ tab: AppTab) -> String {
        switch tab {
        case .home: return appState.loc("tab.home")
        case .abi:
            if appState.isAbiturMode {
                return appState.loc("tab.abi")
            }
            if appState.showsRealschuleFinalExamsTab {
                return appState.loc("realschule.exams.tab")
            }
            return appState.loc("tab.abi")
        case .calendar: return appState.loc("tab.calendar")
        case .more: return appState.loc("tab.more")
        }
    }
}

struct MoreView: View {
    var body: some View {
        ProfileView()
    }
}

#if DEBUG
#Preview("App – iPhone") {
    MainTabView()
        .environment(AppState.previewSample)
        .preferredColorScheme(.dark)
}
#endif
