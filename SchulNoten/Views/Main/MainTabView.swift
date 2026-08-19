import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Home", systemImage: "house.fill") }

            GradesListView()
                .tabItem { Label("Noten", systemImage: "list.bullet.rectangle") }

            ForecastView()
                .tabItem { Label("Prognose", systemImage: "chart.line.uptrend.xyaxis") }

            SchoolCalendarView()
                .tabItem { Label("Kalender", systemImage: "calendar") }

            TimetableView()
                .tabItem { Label("Stundenplan", systemImage: "tablecells") }

            ProfileView()
                .tabItem { Label("Profil", systemImage: "person.fill") }
        }
        .tint(AppTheme.accent)
    }
}
