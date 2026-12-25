import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(AccountManager.self) private var accountManager
    @Environment(CloudSyncService.self) private var cloudSync
    @Environment(\.openURL) private var openURL
    @State private var showEditProfile = false
    @State private var showSchoolSelection = false
    @State private var showNotificationSettings = false
    @State private var showResetConfirmation = false
    @State private var showCloseYearConfirmation = false
    @State private var showChangeGradeSheet = false
    @State private var pendingArchiveId: UUID?
    @State private var showOpenArchiveConfirmation = false
    @State private var pendingGradeChange: PendingGradeChange?
    @State private var showChangeGradeConfirmation = false
    @State private var closeYearBlockedMessage: String?
    @State private var showCloseYearBlocked = false
    @State private var showAlreadyArchivedAlert = false
    @State private var alreadyArchivedTitle = ""
    @State private var legalDocument: LegalDocumentKind?
    @State private var showSchoolTypeConfirmation = false
    @State private var appleErrorMessage: String?

    private enum PendingGradeChange {
        case regularToRegular(GradeLevelSelection)
        case regularToAbitur
        case abiturToRegular(GradeLevelSelection)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    profileHeaderCard
                    goalCard
                    if !appState.data.needsNewYearSetup {
                        schoolYearCard
                    }
                    if !appState.sortedArchivedSchoolYears.isEmpty {
                        archivedYearsCard
                    }
                    settingsCard
                    infoCard
                    legalCard
                    resetAppCard
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("settings.title"))
            .sheet(isPresented: $showEditProfile) { EditProfileView() }
            .sheet(isPresented: $showSchoolSelection) { SchoolSelectionSheet() }
            .sheet(isPresented: $showNotificationSettings) { NotificationSettingsView() }
            .sheet(item: $legalDocument) { document in
                LegalDocumentView(document: document)
            }
            .alert(appleErrorMessage ?? "", isPresented: Binding(
                get: { appleErrorMessage != nil },
                set: { if !$0 { appleErrorMessage = nil } }
            )) {
                Button(appState.loc("common.ok"), role: .cancel) {}
            }
            .alert(appState.loc("settings.resetConfirmTitle"), isPresented: $showResetConfirmation) {
                Button(appState.loc("common.cancel"), role: .cancel) {}
                Button(appState.loc("settings.resetConfirmAction"), role: .destructive) {
                    appState.resetApp()
                }
            } message: {
                Text(appState.loc("settings.resetConfirmMessage"))
            }
            .alert(appState.loc("schoolType.switchTitle"), isPresented: $showSchoolTypeConfirmation) {
                Button(appState.loc("common.cancel"), role: .cancel) {}
                Button(appState.loc("schoolType.switchConfirm")) {
                    appState.beginSchoolTypeSwitch()
                }
            } message: {
                Text(appState.loc("schoolType.switchMessage"))
            }
            .alert(appState.loc("schoolYear.closeConfirmTitle"), isPresented: $showCloseYearConfirmation) {
                Button(appState.loc("common.cancel"), role: .cancel) {}
                Button(appState.loc("schoolYear.closeYearAction")) {
                    let result = appState.closeCurrentSchoolYear()
                    switch result {
                    case .success:
                        break
                    case .alreadyArchived(let displayTitle):
                        alreadyArchivedTitle = displayTitle
                        showAlreadyArchivedAlert = true
                    case .incompleteSubjects, .invalidState:
                        break
                    }
                }
            } message: {
                Text(appState.loc("schoolYear.closeConfirmMessage"))
            }
            .alert(appState.loc("schoolYear.alreadyArchivedTitle"), isPresented: $showAlreadyArchivedAlert) {
                Button(appState.loc("common.ok"), role: .cancel) {}
            } message: {
                Text(appState.loc("schoolYear.alreadyArchivedMessage", alreadyArchivedTitle))
            }
            .alert(appState.loc("schoolYear.closeBlockedTitle"), isPresented: $showCloseYearBlocked) {
                Button(appState.loc("common.ok"), role: .cancel) {}
            } message: {
                Text(closeYearBlockedMessage ?? "")
            }
            .alert(openArchiveTitle, isPresented: $showOpenArchiveConfirmation) {
                Button(appState.loc("common.cancel"), role: .cancel) {
                    pendingArchiveId = nil
                }
                Button(appState.loc("schoolYear.viewAction")) {
                    if let id = pendingArchiveId {
                        appState.openArchivedSchoolYear(id: id)
                    }
                    pendingArchiveId = nil
                }
            } message: {
                Text(openArchiveMessage)
            }
            .alert(changeGradeTitle, isPresented: $showChangeGradeConfirmation) {
                Button(appState.loc("common.cancel"), role: .cancel) {
                    pendingGradeChange = nil
                }
                Button(changeGradeActionTitle) {
                    applyPendingGradeChange()
                    pendingGradeChange = nil
                    showChangeGradeSheet = false
                }
            } message: {
                Text(changeGradeMessage)
            }
            .sheet(isPresented: $showChangeGradeSheet) {
                ChangeGradeLevelSheet { level in
                    let kind = SchoolYearManager.changeKind(from: appState.profile.gradeLevel, to: level)
                    switch kind {
                    case .same:
                        return
                    case .regularToRegular:
                        pendingGradeChange = .regularToRegular(level)
                    case .regularToAbitur:
                        pendingGradeChange = .regularToAbitur
                    case .abiturToRegular:
                        pendingGradeChange = .abiturToRegular(level)
                    }
                    showChangeGradeConfirmation = true
                }
            }
        }
    }

    private var openArchiveTitle: String {
        guard let id = pendingArchiveId,
              let archive = appState.sortedArchivedSchoolYears.first(where: { $0.id == id }) else {
            return appState.loc("schoolYear.viewArchiveTitle")
        }
        return appState.loc("schoolYear.viewArchiveTitleNamed", archive.displayTitle)
    }

    private var openArchiveMessage: String {
        appState.loc("schoolYear.viewArchiveMessage")
    }

    private var changeGradeTitle: String {
        switch pendingGradeChange {
        case .regularToAbitur:
            return appState.loc("schoolYear.switchToAbiturTitle")
        case .abiturToRegular(let level):
            if appState.hasSavedWorkspace(for: level) {
                return appState.loc(
                    "schoolYear.switchToGradeTitle",
                    level.localizedLabel(language: appState.language)
                )
            }
            return appState.loc("schoolYear.switchFromAbiturTitle")
        default:
            return appState.loc("schoolYear.changeGradeTitle")
        }
    }

    private var changeGradeActionTitle: String {
        switch pendingGradeChange {
        case .regularToAbitur:
            return appState.loc("schoolYear.switchToAbiturAction")
        case .abiturToRegular(let level):
            if appState.hasSavedWorkspace(for: level) {
                return appState.loc(
                    "schoolYear.switchToGradeAction",
                    level.localizedLabel(language: appState.language)
                )
            }
            return appState.loc("schoolYear.switchFromAbiturAction")
        default:
            return appState.loc("schoolYear.changeGradeAction")
        }
    }

    private var changeGradeMessage: String {
        switch pendingGradeChange {
        case .regularToAbitur:
            if appState.hasSavedWorkspace(for: .abitur) {
                return appState.loc("schoolYear.switchToAbiturRestoreMessage")
            }
            return appState.loc(
                "schoolYear.switchToAbiturMessage",
                appState.profile.gradeLevel.localizedLabel(language: appState.language)
            )
        case .abiturToRegular(let level):
            let label = level.localizedLabel(language: appState.language)
            if appState.hasSavedWorkspace(for: level) {
                return appState.loc("schoolYear.switchToGradeRestoreMessage", label)
            }
            return appState.loc("schoolYear.switchFromAbiturMessage")
        case .regularToRegular(let level):
            return appState.loc(
                "schoolYear.changeGradeMessageNamed",
                appState.profile.gradeLevel.localizedLabel(language: appState.language),
                level.localizedLabel(language: appState.language)
            )
        case nil:
            return appState.loc("schoolYear.changeGradeMessage")
        }
    }

    private func applyPendingGradeChange() {
        switch pendingGradeChange {
        case .regularToRegular(let level):
            appState.changeCurrentGradeLevel(to: level)
        case .regularToAbitur:
            appState.transitionToAbiturMode()
        case .abiturToRegular(let level):
            appState.transitionFromAbiturToRegular(gradeLevel: level)
        case nil:
            break
        }
    }

    private var schoolYearCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("schoolYear.sectionTitle"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            infoRow(
                title: appState.loc("settings.schoolYear"),
                value: appState.profile.schoolYearLabel
            )
            infoRow(
                title: appState.loc("settings.gradeLevel"),
                value: appState.profile.gradeLevel.localizedLabel(language: appState.language)
            )

            if !appState.isViewingArchivedYear {
                settingsButton(appState.loc("schoolYear.changeGrade")) {
                    showChangeGradeSheet = true
                }

                Button {
                    if appState.canCloseCurrentSchoolYear {
                        showCloseYearConfirmation = true
                    } else {
                        let missing = appState.subjectsMissingGradesForClose.map(\.name).joined(separator: ", ")
                        closeYearBlockedMessage = appState.loc("schoolYear.closeBlockedMessage", missing)
                        showCloseYearBlocked = true
                    }
                } label: {
                    HStack {
                        Text(appState.loc("schoolYear.closeYear"))
                            .foregroundStyle(AppTheme.primaryText)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 12)
                    .background(AppTheme.cardBackground.opacity(0.65))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
                }
                .buttonStyle(.plain)
            }
        }
        .darkCard()
    }

    private var archivedYearsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("schoolYear.archivedSectionTitle"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            ForEach(appState.sortedArchivedSchoolYears) { archive in
                Button {
                    pendingArchiveId = archive.id
                    showOpenArchiveConfirmation = true
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(archive.displayTitle)
                                .foregroundStyle(AppTheme.primaryText)
                            Text(archive.schoolYearLabel)
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        Spacer()
                        if !archive.isClosed {
                            Text(appState.loc("schoolYear.archiveOpenBadge"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(AppTheme.warning)
                        }
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, 12)
                    .background(AppTheme.cardBackground.opacity(0.65))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
                }
                .buttonStyle(.plain)
            }
        }
        .darkCard()
    }

    private var profileHeaderCard: some View {
        HStack(spacing: 16) {
            ProfileTargetIcon(size: 52)

            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(profileSchoolLabel)
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 8)

                    Button {
                        showSchoolSelection = true
                    } label: {
                        Text(appState.loc("common.edit"))
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                }

                Text(appState.profile.bundesland.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)

                Text(appState.profile.schoolType.localizedLabel(language: appState.language))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
        }
        .darkCard()
    }

    private var profileSchoolLabel: String {
        let school = appState.profile.schule.trimmingCharacters(in: .whitespacesAndNewlines)
        return school.isEmpty
            ? appState.profile.schoolType.localizedLabel(language: appState.language)
            : school
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("settings.section.goal"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            HStack {
                Text(appState.loc("settings.overallTarget"))
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Text(appState.gradingScale.formatScoreDisplay(appState.currentGoalTarget))
                    .font(.headline.bold())
                    .foregroundStyle(AppTheme.scoreColor(for: appState.currentGoalTarget, scale: appState.gradingScale))
            }
        }
        .darkCard()
    }

    /// A device-only Apple login must not look signed in once Supabase is configured.
    private var showsAppleSignedInRow: Bool {
        if GradeAimCloudConfig.isConfigured {
            return accountManager.isCloudSession
        }
        return accountManager.isSignedIn
    }

    private var settingsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("settings.section.settings"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            settingsButton(appState.loc("settings.profile")) { showEditProfile = true }
            settingsButton(appState.loc("schoolType.switchAction")) {
                showSchoolTypeConfirmation = true
            }
            settingsButton(appState.loc("settings.notifications")) { showNotificationSettings = true }
            #if DEBUG
            settingsButton(appState.loc("tutorial.preview")) {
                TutorialStore().resetForDebugPreview()
            }
            #endif
            if showsAppleSignedInRow {
                NavigationLink {
                    AccountSyncHubView()
                } label: {
                    settingsRow(appState.loc("account.signedInWithApple"), quiet: true)
                }
                .buttonStyle(.plain)
            } else {
                SignInWithAppleButtonView(mode: .signIn, isEnabled: true) {
                    Task { await signInWithApple() }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 50)
                .padding(.horizontal, 12)
                .accessibilityLabel(appState.loc("account.signInApple"))
            }

            HStack {
                Text(appState.loc("settings.language"))
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Picker("", selection: Binding(
                    get: { appState.profile.language },
                    set: { newValue in
                        appState.profile.language = newValue
                        appState.persist()
                    }
                )) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName(using: appState.language)).tag(language)
                    }
                }
                .labelsHidden()
                .tint(AppTheme.accent)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(AppTheme.cardBackground.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
        }
        .darkCard()
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("settings.section.info"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            infoRow(title: appState.loc("settings.subjects"), value: "\(appState.data.subjects.count)")
            infoRow(title: appState.loc("settings.performances"), value: "\(appState.configuredGradeCount)")

            settingsIconButton(
                title: appState.loc("settings.rateApp"),
                systemImage: "star.fill"
            ) {
                guard let url = AppStoreLinks.writeReviewURL else { return }
                openURL(url)
            }
            .accessibilityLabel(appState.loc("settings.rateApp"))
        }
        .darkCard()
    }

    private var legalCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(appState.loc("settings.section.legal"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)

            settingsButton(appState.loc("legal.privacy")) { legalDocument = .privacy }
            settingsButton(appState.loc("legal.impressum")) { legalDocument = .impressum }
        }
        .darkCard()
    }

    private var resetAppCard: some View {
        Button(role: .destructive) {
            showResetConfirmation = true
        } label: {
            Text(appState.loc("settings.resetApp"))
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .foregroundStyle(AppTheme.danger)
        .darkCard()
    }

    private func settingsButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            settingsRow(title, quiet: false)
        }
        .buttonStyle(.plain)
    }

    private func settingsRow(_ title: String, quiet: Bool) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(quiet ? AppTheme.secondaryText : AppTheme.primaryText)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText.opacity(quiet ? 0.7 : 1))
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 12)
        .background(AppTheme.cardBackground.opacity(quiet ? 0.4 : 0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
    }

    private func signInWithApple() async {
        do {
            let result = try await AccountAuthService.shared.signInWithApple()
            try await AccountSignInFlow.finishApple(
                result,
                accountManager: accountManager,
                cloudSync: cloudSync,
                appState: appState
            )
        } catch {
            appleErrorMessage = AccountSignInFlow.message(for: error) { appState.loc($0) }
        }
    }

    private func settingsIconButton(
        title: String,
        systemImage: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(AppTheme.accent.opacity(0.2))
                        .frame(width: 32, height: 32)
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.accent)
                }
                .accessibilityHidden(true)

                Text(title)
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.secondaryText)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(AppTheme.cardBackground.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
        }
        .buttonStyle(.plain)
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.primaryText)
            Spacer()
            Text(value)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 12)
        .background(AppTheme.cardBackground.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
    }
}

struct EditProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var bundesland: Bundesland = .bayern

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(appState.loc("settings.state"))
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)

                    BundeslandSelectionGrid(selection: $bundesland)
                }
                .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("settings.editProfile"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(appState.loc("common.cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.save")) {
                        appState.updateBundesland(bundesland)
                        dismiss()
                    }
                }
            }
            .onAppear {
                bundesland = appState.profile.bundesland
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct NotificationSettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var settings: NotificationSettings = .default
    @State private var eveningTime = Calendar.current.date(from: DateComponents(hour: 20, minute: 0)) ?? Date()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    settingsToggleCard(title: appState.loc("settings.enableNotifications"), isOn: $settings.globalEnabled)
                        .onChange(of: settings.globalEnabled) { _, enabled in
                            if enabled { Task { _ = await SmartNotificationService.requestPermission() } }
                        }

                    if settings.globalEnabled {
                        timingCard
                        perSubjectCard
                    }
                }
                .padding(12)
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("settings.notificationsTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(appState.loc("common.cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.save")) {
                        syncEveningTimeToSettings()
                        appState.notificationSettings = settings
                        dismiss()
                    }
                }
            }
            .onAppear {
                settings = appState.notificationSettings
                eveningTime = eveningDate(from: settings)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var timingCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(appState.loc("settings.timing"))
            settingsToggleRow(title: appState.loc("settings.eveningBefore"), isOn: $settings.remindEveningBefore)

            if settings.remindEveningBefore {
                daysBeforeRow

                HStack {
                    Text(appState.loc("settings.eveningTime"))
                        .foregroundStyle(AppTheme.primaryText)
                    Spacer()
                    DatePicker(
                        "",
                        selection: $eveningTime,
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                    .colorScheme(.dark)
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(AppTheme.cardBackground.opacity(0.65))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
            }
        }
        .darkCard()
    }

    private var daysBeforeRow: some View {
        HStack {
            Text(appState.loc("settings.daysBefore"))
                .foregroundStyle(AppTheme.primaryText)
            Spacer()
            HStack(spacing: 0) {
                stepperButton(systemName: "minus") {
                    settings.daysBeforeEvent = max(1, settings.daysBeforeEvent - 1)
                }
                Text("\(settings.daysBeforeEvent)")
                    .font(.headline.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .frame(minWidth: 36)
                stepperButton(systemName: "plus") {
                    settings.daysBeforeEvent = min(14, settings.daysBeforeEvent + 1)
                }
            }
            .padding(3)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.cardBorder, lineWidth: 1))
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(AppTheme.cardBackground.opacity(0.65))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
    }

    private func stepperButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.caption.weight(.bold))
                .foregroundStyle(AppTheme.primaryText)
                .frame(width: 32, height: 28)
                .background(Color.white.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
    }

    private func eveningDate(from settings: NotificationSettings) -> Date {
        Calendar.current.date(
            from: DateComponents(hour: settings.eveningBeforeHour, minute: settings.eveningBeforeMinute)
        ) ?? Date()
    }

    private func syncEveningTimeToSettings() {
        let components = Calendar.current.dateComponents([.hour, .minute], from: eveningTime)
        settings.eveningBeforeHour = components.hour ?? 20
        settings.eveningBeforeMinute = components.minute ?? 0
    }

    private var perSubjectCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(appState.loc("settings.perSubject"))
            ForEach(appState.data.subjects) { subject in
                settingsToggleRow(
                    title: subject.name,
                    isOn: Binding(
                        get: { subject.notificationsEnabled },
                        set: { newValue in
                            var updated = subject
                            updated.notificationsEnabled = newValue
                            appState.updateSubject(updated)
                        }
                    )
                )
            }
        }
        .darkCard()
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(AppTheme.secondaryText)
            .tracking(1.1)
    }

    private func settingsToggleCard(title: String, isOn: Binding<Bool>) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            settingsToggleRow(title: title, isOn: isOn)
        }
        .darkCard()
    }

    private func settingsToggleRow(title: String, isOn: Binding<Bool>) -> some View {
        Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack {
                Text(title)
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(isOn.wrappedValue ? AppTheme.accent.opacity(0.22) : Color.white.opacity(0.06))
                        .frame(width: 28, height: 28)
                    Image(systemName: isOn.wrappedValue ? "checkmark" : "")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(isOn.wrappedValue ? AppTheme.accent : .clear)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(AppTheme.cardBackground.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder.opacity(0.5)))
        }
        .buttonStyle(.plain)
    }
}
