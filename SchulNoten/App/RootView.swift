import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var appState
    @State private var showSplash = true

    var body: some View {
        ResponsiveAppContainer {
            if showSplash {
                SplashView { showSplash = false }
            } else if appState.isSchoolTypeSwitchFlow {
                OnboardingView()
            } else if appState.data.needsNewYearSetup {
                NewYearSetupView()
            } else if appState.profile.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .onAppear {
            TutorialStore().prepareEligibility(
                hasCompletedSchoolSetup: appState.profile.hasCompletedOnboarding
            )
        }
    }
}

#if DEBUG
#Preview("App Start") {
    RootView()
        .environment(AppState.previewSample)
        .preferredColorScheme(.dark)
}
#endif
