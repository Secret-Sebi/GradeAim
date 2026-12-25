import Foundation
import Network

@MainActor
@Observable
final class CloudSyncService {
    static let shared = CloudSyncService()

    static let skipLegacyMergeKey = "gradeaim.cloud.skipLegacyMerge"

    private enum Keys {
        static let pendingPush = "gradeaim.cloud.pendingPush"
        static let localRevision = "gradeaim.cloud.localRevision"
    }

    private(set) var isBootstrapping = false
    private(set) var bootstrapProgressKey = "account.bootstrap.loading"

    private weak var appState: AppState?
    private var pushTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var pathMonitor: NWPathMonitor?
    private var isOnline = true
    private var cloudRevision: Int64 = 0
    private var isPushInFlight = false

    private init() {
        startNetworkMonitor()
    }

    func bind(appState: AppState) {
        self.appState = appState
    }

    var pendingPush: Bool {
        get { UserDefaults.standard.bool(forKey: Keys.pendingPush) }
        set { UserDefaults.standard.set(newValue, forKey: Keys.pendingPush) }
    }

    func schedulePush() {
        guard AccountManager.shared.isCloudSession else { return }
        pendingPush = true
        pushTask?.cancel()
        pushTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            guard !Task.isCancelled else { return }
            await self?.pushIfNeeded()
        }
    }

    func onScenePhaseActive() {
        Task { await pullRemote() }
        startPolling()
    }

    func prepareForAccountSwitch() {
        pushTask?.cancel()
        pushTask = nil
        pollTask?.cancel()
        pollTask = nil
        pendingPush = false
        cloudRevision = 0
        isPushInFlight = false
        UserDefaults.standard.set(0, forKey: Keys.localRevision)
    }

    func onScenePhaseBackground() {
        pollTask?.cancel()
        pollTask = nil
    }

    func bootstrapAfterLogin() async throws {
        guard let appState, let session = AccountManager.shared.session, !session.isLocalApple else { return }
        isBootstrapping = true
        bootstrapProgressKey = "account.bootstrap.loading"
        AccountManager.shared.setSyncStatus(.syncing)
        defer {
            isBootstrapping = false
            startPolling()
        }

        DataStore.shared.configure(userId: session.userId)
        var local = DataStore.shared.load()
        let skipLegacyMerge = UserDefaults.standard.bool(forKey: Self.skipLegacyMergeKey)
        if skipLegacyMerge {
            UserDefaults.standard.set(false, forKey: Self.skipLegacyMergeKey)
        }

        if !skipLegacyMerge, let legacy = DataStore.shared.loadLegacySnapshot(), !legacyIsEmpty(legacy) {
            if localIsEmpty(local) {
                local = legacy
            } else {
                local = AppDataMerger.merge(local: local, remote: legacy)
            }
            DataStore.shared.save(local)
        }

        do {
            let token = try await AccountManager.shared.validAccessToken()
            if let remote = try await SupabaseHTTPClient.shared.fetchSnapshot(accessToken: token) {
                cloudRevision = remote.revision
                UserDefaults.standard.set(cloudRevision, forKey: Keys.localRevision)
                if localIsEmpty(local) {
                    local = remote.payload
                } else {
                    local = AppDataMerger.merge(local: local, remote: remote.payload)
                }
                let cleaned = withoutPreviousAccountSubjects(local)
                if cleaned != remote.payload {
                    pendingPush = true
                }
                local = cleaned
            } else if !localIsEmpty(local) {
                pendingPush = true
            }

            appState.data = local
            appState.finishLaunchSetup()
            DataStore.shared.save(appState.data)
            await pushIfNeeded()
            AccountManager.shared.setSyncStatus(isOnline ? .synced : .offline)
        } catch {
            appState.data = local
            appState.finishLaunchSetup()
            AccountManager.shared.setSyncStatus(.error(error.localizedDescription))
            throw error
        }
    }

    func pushIfNeeded() async {
        guard !isPushInFlight, pendingPush, let appState, AccountManager.shared.isCloudSession, isOnline else {
            if !isOnline { AccountManager.shared.setSyncStatus(.offline) }
            return
        }
        isPushInFlight = true
        AccountManager.shared.setSyncStatus(.syncing)
        defer { isPushInFlight = false }

        do {
            let token = try await AccountManager.shared.validAccessToken()
            let expected = cloudRevision
            let row = try await SupabaseHTTPClient.shared.pushSnapshot(
                expectedRevision: expected,
                payload: appState.data,
                accessToken: token
            )
            cloudRevision = row.revision
            UserDefaults.standard.set(cloudRevision, forKey: Keys.localRevision)
            pendingPush = false
            AccountManager.shared.setSyncStatus(.synced)
        } catch SupabaseHTTPError.revisionConflict {
            await resolveConflictAndRetry()
        } catch {
            AccountManager.shared.setSyncStatus(isOnline ? .error(error.localizedDescription) : .offline)
        }
    }

    func pullRemote() async {
        guard let appState, AccountManager.shared.isCloudSession, isOnline else { return }
        AccountManager.shared.setSyncStatus(.syncing)
        do {
            let token = try await AccountManager.shared.validAccessToken()
            guard let remote = try await SupabaseHTTPClient.shared.fetchSnapshot(accessToken: token) else {
                AccountManager.shared.setSyncStatus(.synced)
                return
            }
            if remote.revision <= cloudRevision, !pendingPush {
                AccountManager.shared.setSyncStatus(.synced)
                return
            }
            if remote.revision > cloudRevision {
                let merged = AppDataMerger.merge(local: appState.data, remote: remote.payload)
                let cleaned = withoutPreviousAccountSubjects(merged)
                applySnapshot(cleaned, to: appState)
                cloudRevision = remote.revision
                UserDefaults.standard.set(cloudRevision, forKey: Keys.localRevision)
                DataStore.shared.save(appState.data)
                if cleaned != remote.payload {
                    pendingPush = true
                }
                if pendingPush {
                    await pushIfNeeded()
                } else {
                    AccountManager.shared.setSyncStatus(.synced)
                }
            } else {
                let cleaned = withoutPreviousAccountSubjects(appState.data)
                if cleaned != appState.data {
                    applySnapshot(cleaned, to: appState)
                    DataStore.shared.save(appState.data)
                    if cleaned != remote.payload {
                        pendingPush = true
                    }
                }
                await pushIfNeeded()
            }
        } catch {
            AccountManager.shared.setSyncStatus(isOnline ? .error(error.localizedDescription) : .offline)
        }
    }

    private func resolveConflictAndRetry() async {
        guard let appState else { return }
        do {
            let token = try await AccountManager.shared.validAccessToken()
            guard let remote = try await SupabaseHTTPClient.shared.fetchSnapshot(accessToken: token) else {
                cloudRevision = 0
                await pushIfNeeded()
                return
            }
            cloudRevision = remote.revision
            let merged = AppDataMerger.merge(local: appState.data, remote: remote.payload)
            let cleaned = withoutPreviousAccountSubjects(merged)
            applySnapshot(cleaned, to: appState)
            DataStore.shared.save(appState.data)
            if cleaned != remote.payload {
                pendingPush = true
            }
            await pushIfNeeded()
        } catch {
            AccountManager.shared.setSyncStatus(.error(error.localizedDescription))
        }
    }

    private func applySnapshot(_ snapshot: AppData, to appState: AppState) {
        appState.applyCloudSnapshot(snapshot)
    }

    /// Subject IDs in the pre-login file. The signed-in account already has its own
    /// Mathe, Deutsch and Englisch, so these old copies are removed after each sync.
    private func withoutPreviousAccountSubjects(_ data: AppData) -> AppData {
        let deviceIds = Set(DataStore.shared.loadLegacySnapshot()?.subjects.map(\.id) ?? [])
        guard !deviceIds.isEmpty else { return data }
        return AppDataMerger.removingPreviousAccountDuplicates(account: data, deviceSubjectIds: deviceIds)
    }

    private func localIsEmpty(_ data: AppData) -> Bool {
        data.subjects.isEmpty && data.grades.isEmpty && !data.profile.hasCompletedOnboarding
    }

    private func legacyIsEmpty(_ data: AppData) -> Bool {
        localIsEmpty(data)
    }

    private func startNetworkMonitor() {
        let monitor = NWPathMonitor()
        pathMonitor = monitor
        monitor.pathUpdateHandler = { [weak self] path in
            Task { @MainActor [weak self] in
                guard let self else { return }
                isOnline = path.status == .satisfied
                if isOnline {
                    await pushIfNeeded()
                    await pullRemote()
                } else {
                    AccountManager.shared.setSyncStatus(.offline)
                }
            }
        }
        monitor.start(queue: DispatchQueue(label: "gradeaim.network"))
    }

    private func startPolling() {
        pollTask?.cancel()
        guard AccountManager.shared.isCloudSession else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                guard !Task.isCancelled else { break }
                await self?.pullRemote()
            }
        }
    }
}
