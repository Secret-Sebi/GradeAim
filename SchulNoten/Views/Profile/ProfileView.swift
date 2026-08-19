import SwiftUI

struct ProfileView: View {
    @Environment(AppState.self) private var appState
    @State private var showEditProfile = false
    @State private var showWeightSettings = false
    @State private var showNotificationSettings = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 16) {
                        Image(systemName: "graduationcap.fill")
                            .font(.largeTitle)
                            .foregroundStyle(AppTheme.accent)
                            .frame(width: 56, height: 56)
                            .background(AppTheme.accent.opacity(0.15))
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text(appState.profile.jahrgangsstufe.isEmpty ? "Oberstufe" : appState.profile.jahrgangsstufe)
                                .font(.headline)
                                .foregroundStyle(AppTheme.primaryText)
                            Text(appState.profile.schule.isEmpty ? "Gymnasium" : appState.profile.schule)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                            Text("\(appState.profile.bundesland.rawValue) · \(appState.profile.bundesland.gymnasiumModelLabel)")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    .listRowBackground(AppTheme.cardBackground)
                }

                Section("Ziel") {
                    HStack {
                        Text("Zielschnitt")
                        Spacer()
                        Text("\(GradeCalculator.formatAverage(appState.profile.targetPoints)) Pkt.")
                            .bold()
                            .foregroundStyle(AppTheme.pointColor(for: appState.profile.targetPoints))
                    }
                    .listRowBackground(AppTheme.cardBackground)

                    if !appState.profile.personalGoal.isEmpty {
                        Text(appState.profile.personalGoal)
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondaryText)
                            .listRowBackground(AppTheme.cardBackground)
                    }
                }

                Section("Einstellungen") {
                    Button("Profil bearbeiten") { showEditProfile = true }
                        .listRowBackground(AppTheme.cardBackground)
                    Button("Gewichtungen anpassen") { showWeightSettings = true }
                        .listRowBackground(AppTheme.cardBackground)
                    Button("Erinnerungen") { showNotificationSettings = true }
                        .listRowBackground(AppTheme.cardBackground)
                }

                Section("Info") {
                    HStack {
                        Text("Fächer")
                        Spacer()
                        Text("\(appState.data.subjects.count)")
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .listRowBackground(AppTheme.cardBackground)
                    HStack {
                        Text("Leistungen")
                        Spacer()
                        Text("\(appState.data.grades.count)")
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .listRowBackground(AppTheme.cardBackground)
                }

                Section {
                    Button("Einrichtung wiederholen", role: .destructive) {
                        appState.resetOnboarding()
                    }
                    .listRowBackground(AppTheme.cardBackground)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.screenBackground)
            .navigationTitle("Profil")
            .sheet(isPresented: $showEditProfile) { EditProfileView() }
            .sheet(isPresented: $showWeightSettings) { WeightSettingsView() }
            .sheet(isPresented: $showNotificationSettings) { NotificationSettingsView() }
        }
    }
}

struct EditProfileView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var bundesland: Bundesland = .bayern
    @State private var schule = ""
    @State private var jahrgangsstufe = "Q1"
    @State private var schoolYear = ""
    @State private var targetPoints = 12.0
    @State private var personalGoal = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Gymnasium") {
                    Picker("Bundesland", selection: $bundesland) {
                        ForEach(Bundesland.allCases) { land in
                            Text(land.rawValue).tag(land)
                        }
                    }
                    Text(bundesland.gymnasiumModelLabel)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    TextField("Schule", text: $schule)
                    Picker("Jahrgangsstufe", selection: $jahrgangsstufe) {
                        ForEach(Bundesland.oberstufenStufen, id: \.self) { stufe in
                            Text(stufe).tag(stufe)
                        }
                    }
                    TextField("Schuljahr", text: $schoolYear)
                }

                Section("Ziel") {
                    VStack(alignment: .leading) {
                        Text("Ziel: \(GradeCalculator.formatAverage(targetPoints)) Punkte")
                        Slider(value: $targetPoints, in: 0...15, step: 0.5)
                    }
                    TextField("Persönliches Ziel", text: $personalGoal, axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.screenBackground)
            .navigationTitle("Profil bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        appState.profile = UserProfile(
                            bundesland: bundesland,
                            schule: schule,
                            jahrgangsstufe: jahrgangsstufe,
                            schoolYearLabel: schoolYear,
                            targetPoints: targetPoints,
                            personalGoal: personalGoal,
                            hasCompletedOnboarding: true
                        )
                        dismiss()
                    }
                }
            }
            .onAppear {
                let p = appState.profile
                bundesland = p.bundesland
                schule = p.schule
                jahrgangsstufe = p.jahrgangsstufe
                schoolYear = p.schoolYearLabel
                targetPoints = p.targetPoints
                personalGoal = p.personalGoal
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct WeightSettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Gewichtungen können je nach Schule unterschiedlich sein. Passe sie an deine Situation an.")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                }

                Section("Leistungsarten") {
                    ForEach(GradeType.allCases) { type in
                        HStack {
                            Text(type.rawValue)
                            Spacer()
                            Stepper(
                                value: Binding(
                                    get: { appState.weight(for: type) },
                                    set: { appState.setWeight($0, for: type) }
                                ),
                                in: 0.5...5.0,
                                step: 0.5
                            ) {
                                Text(String(format: "%.1f", appState.weight(for: type)))
                                    .monospacedDigit()
                                    .frame(width: 36)
                            }
                        }
                    }
                }

                Section {
                    Button("Auf Standard zurücksetzen") {
                        appState.data.gradeTypeWeights = GradeType.defaultWeights
                        appState.persist()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.screenBackground)
            .navigationTitle("Gewichtungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Fertig") { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }
}

struct NotificationSettingsView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var settings: NotificationSettings = .default

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Benachrichtigungen aktivieren", isOn: $settings.globalEnabled)
                        .onChange(of: settings.globalEnabled) { _, enabled in
                            if enabled { Task { _ = await SmartNotificationService.requestPermission() } }
                        }
                    Toggle("KI-Erinnerungen", isOn: $settings.aiEnabled)
                }

                if settings.globalEnabled {
                    Section("Zeitpunkt") {
                        Toggle("Am Vorabend (20 Uhr)", isOn: $settings.remindEveningBefore)
                        Toggle("Am Morgen des Tages (7:30 Uhr)", isOn: $settings.remindMorningOf)
                        Stepper("\(settings.daysBeforeLesson) Tag(e) vor Prüfungen", value: $settings.daysBeforeLesson, in: 1...5)
                    }

                    Section("Prüfungstypen") {
                        Toggle("Tests", isOn: $settings.notifyForTests)
                        Toggle("Klausuren", isOn: $settings.notifyForKlausuren)
                        Toggle("Sonstige Prüfungen", isOn: $settings.notifyForOtherExams)
                    }

                    Section("Motivationsstil") {
                        Picker("Stil", selection: $settings.motivationStyle) {
                            ForEach(MotivationStyle.allCases) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                    }

                    Section("Benachrichtigungen pro Fach") {
                        ForEach(appState.data.subjects) { subject in
                            Toggle(subject.name, isOn: Binding(
                                get: { subject.notificationsEnabled },
                                set: { newValue in
                                    var updated = subject
                                    updated.notificationsEnabled = newValue
                                    appState.updateSubject(updated)
                                }
                            ))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.bg)
            .navigationTitle("Erinnerungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") {
                        appState.notificationSettings = settings
                        dismiss()
                    }
                }
            }
            .onAppear { settings = appState.notificationSettings }
        }
        .preferredColorScheme(.dark)
    }
}
