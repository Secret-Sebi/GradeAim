import SwiftUI
import UIKit

enum AppBootstrap {
    static let windowBackground = UIColor(red: 10 / 255, green: 10 / 255, blue: 15 / 255, alpha: 1)

    static func configure() {
        UITableView.appearance().backgroundColor = windowBackground
        UICollectionView.appearance().backgroundColor = windowBackground

        let tabAppearance = UITabBarAppearance()
        tabAppearance.configureWithOpaqueBackground()
        tabAppearance.backgroundColor = UIColor(red: 28 / 255, green: 28 / 255, blue: 30 / 255, alpha: 1)
        UITabBar.appearance().standardAppearance = tabAppearance
        UITabBar.appearance().scrollEdgeAppearance = tabAppearance
        UITabBar.appearance().itemPositioning = .fill

        let navAppearance = UINavigationBarAppearance()
        navAppearance.configureWithOpaqueBackground()
        navAppearance.backgroundColor = windowBackground
        navAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]
        UINavigationBar.appearance().standardAppearance = navAppearance
        UINavigationBar.appearance().scrollEdgeAppearance = navAppearance
        UINavigationBar.appearance().compactAppearance = navAppearance
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        AppBootstrap.configure()
        return true
    }
}

@main
struct SchulNotenApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var appState = AppState()
    @State private var accountManager = AccountManager.shared
    @State private var cloudSync = CloudSyncService.shared

    init() {
        AppBootstrap.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(appState)
                .environment(accountManager)
                .environment(cloudSync)
                .background(AppTheme.screenBackground.ignoresSafeArea())
                .preferredColorScheme(.dark)
                .task {
                    cloudSync.bind(appState: appState)
                    await accountManager.restoreSessionIfNeeded()
                    if accountManager.isCloudSession {
                        try? await cloudSync.bootstrapAfterLogin()
                    } else {
                        appState.finishLaunchSetup()
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    switch phase {
                    case .active:
                        cloudSync.onScenePhaseActive()
                    case .background:
                        cloudSync.onScenePhaseBackground()
                    default:
                        break
                    }
                }
        }
    }
}
