import SwiftUI

struct AccountSettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountManager.self) private var accountManager
    @Environment(CloudSyncService.self) private var cloudSync
    @Environment(\.dismiss) private var dismiss

    @State private var showSignOutConfirm = false
    @State private var showDeleteConfirm = false
    @State private var isDeleting = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                accountCard
                syncCard
                actionsCard
            }
            .padding(12)
        }
        .background(AppTheme.screenBackground)
        .navigationTitle(appState.loc("account.settingsTitle"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(appState.loc("account.signOutConfirmTitle"), isPresented: $showSignOutConfirm) {
            Button(appState.loc("common.cancel"), role: .cancel) {}
            Button(appState.loc("account.signOut"), role: .destructive) {
                accountManager.signOutKeepingGrades(appState: appState)
                dismiss()
            }
        } message: {
            Text(appState.loc("account.signOutConfirmMessage"))
        }
        .alert(appState.loc("account.deleteConfirmTitle"), isPresented: $showDeleteConfirm) {
            Button(appState.loc("common.cancel"), role: .cancel) {}
            Button(appState.loc("account.deleteAccount"), role: .destructive) {
                Task { await deleteAccount() }
            }
        } message: {
            Text(appState.loc("account.deleteConfirmMessage"))
        }
        .alert(errorMessage ?? "", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button(appState.loc("common.ok"), role: .cancel) {}
        }
    }

    private var accountCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(appState.loc("account.sectionAccount"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            if let email = accountManager.session?.email {
                row(appState.loc("account.email"), value: email)
            }
            if let username = accountManager.session?.username, !username.isEmpty {
                row(appState.loc("account.username"), value: username)
            }
            row(appState.loc("account.userId"), value: accountManager.session?.userId ?? "—")
        }
        .darkCard()
    }

    private var syncCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(appState.loc("account.sectionSync"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)

            HStack {
                Text(appState.loc("account.syncStatus"))
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Text(syncStatusLabel)
                    .foregroundStyle(syncStatusColor)
            }
            .padding(.vertical, 4)

            if cloudSync.pendingPush {
                Text(appState.loc("account.pendingUpload"))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }

            Button(appState.loc("account.syncNow")) {
                Task {
                    await cloudSync.pullRemote()
                    await cloudSync.pushIfNeeded()
                }
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.accent)
        }
        .darkCard()
    }

    private var actionsCard: some View {
        VStack(spacing: 10) {
            Button(appState.loc("account.signOut")) {
                showSignOutConfirm = true
            }
            .font(.headline)
            .foregroundStyle(AppTheme.warning)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)

            Button {
                showDeleteConfirm = true
            } label: {
                Group {
                    if isDeleting {
                        ProgressView().tint(.white)
                    } else {
                        Text(appState.loc("account.deleteAccount"))
                    }
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.red.opacity(0.85))
                .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .disabled(isDeleting)
        }
        .darkCard()
    }

    private func row(_ title: String, value: String) -> some View {
        HStack(alignment: .top) {
            Text(title)
                .foregroundStyle(AppTheme.secondaryText)
            Spacer()
            Text(value)
                .multilineTextAlignment(.trailing)
                .foregroundStyle(AppTheme.primaryText)
        }
        .font(.subheadline)
        .padding(.vertical, 4)
    }

    private var syncStatusLabel: String {
        switch accountManager.syncStatus {
        case .synced: return appState.loc("account.syncSynced")
        case .syncing: return appState.loc("account.syncSyncing")
        case .offline: return appState.loc("account.syncOffline")
        case .error: return appState.loc("account.syncError")
        }
    }

    private var syncStatusColor: Color {
        switch accountManager.syncStatus {
        case .synced: return .green
        case .syncing: return AppTheme.accent
        case .offline: return AppTheme.secondaryText
        case .error: return AppTheme.warning
        }
    }

    private func deleteAccount() async {
        isDeleting = true
        defer { isDeleting = false }
        do {
            try await accountManager.deleteAccount(appState: appState)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
