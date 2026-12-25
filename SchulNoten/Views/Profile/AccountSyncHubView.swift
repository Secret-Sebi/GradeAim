import SwiftUI

struct AccountSyncHubView: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountManager.self) private var accountManager

    @State private var showSignOutAppleConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Button(appState.loc("account.signOutApple")) {
                    showSignOutAppleConfirm = true
                }
                .font(.headline)
                .foregroundStyle(AppTheme.warning)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppTheme.cardBackground.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(12)
        }
        .background(AppTheme.screenBackground)
        .navigationTitle(appState.loc("account.signedInWithApple"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(appState.loc("account.signOutAppleTitle"), isPresented: $showSignOutAppleConfirm) {
            Button(appState.loc("common.cancel"), role: .cancel) {}
            Button(appState.loc("account.signOutApple"), role: .destructive) {
                accountManager.signOutKeepingGrades(appState: appState)
            }
        }
    }
}
