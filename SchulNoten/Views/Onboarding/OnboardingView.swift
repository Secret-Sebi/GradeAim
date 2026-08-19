import SwiftUI

struct OnboardingView: View {
    @Environment(AppState.self) private var appState

    @State private var step = 0
    @State private var bundesland: Bundesland = .bayern
    @State private var schule = ""
    @State private var jahrgangsstufe = "Q1"
    @State private var schoolYear = UserProfile.currentSchoolYearLabel()
    @State private var targetPoints = 12.0
    @State private var personalGoal = ""
    @State private var selectedSubjects: Set<String> = ["Mathematik", "Deutsch", "Englisch"]

    private let totalSteps = 4

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressBar.padding(.horizontal).padding(.top, 8)

                TabView(selection: $step) {
                    welcomeStep.tag(0)
                    schoolStep.tag(1)
                    goalStep.tag(2)
                    subjectsStep.tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                navigationButtons.padding()
            }
            .background(AppTheme.screenBackground)
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.dark)
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1)).frame(height: 4)
                Capsule()
                    .fill(AppTheme.accent)
                    .frame(width: geo.size.width * CGFloat(step + 1) / CGFloat(totalSteps), height: 4)
            }
        }
        .frame(height: 4)
    }

    private var welcomeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 72))
                .foregroundStyle(AppTheme.accent)
            VStack(spacing: 12) {
                Text("SchulNoten")
                    .font(.largeTitle.bold())
                    .foregroundStyle(AppTheme.primaryText)
                Text("Dein Punkte-Tracker für die gymnasiale Oberstufe")
                    .font(.title3)
                    .foregroundStyle(AppTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            Spacer()
        }
    }

    private var schoolStep: some View {
        Form {
            Section("Dein Gymnasium") {
                Picker("Bundesland", selection: $bundesland) {
                    ForEach(Bundesland.allCases) { land in
                        Text(land.rawValue).tag(land)
                    }
                }
                Text("Modell: \(bundesland.gymnasiumModelLabel)")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                TextField("Name der Schule", text: $schule)
                Picker("Jahrgangsstufe", selection: $jahrgangsstufe) {
                    ForEach(Bundesland.oberstufenStufen, id: \.self) { stufe in
                        Text(stufe).tag(stufe)
                    }
                }
                TextField("Schuljahr (z. B. 2025/26)", text: $schoolYear)
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var goalStep: some View {
        Form {
            Section("Dein Ziel") {
                VStack(alignment: .leading) {
                    Text("Ziel: \(GradeCalculator.formatAverage(targetPoints)) Punkte")
                        .foregroundStyle(AppTheme.primaryText)
                    Slider(value: $targetPoints, in: 0...15, step: 0.5)
                }
                TextField("Persönliches Ziel (optional)", text: $personalGoal, axis: .vertical)
                    .lineLimit(2...4)
            }
            Section {
                Text("Beispiel: „Mein Ziel für dieses Schuljahr: 13 Punkte“")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var subjectsStep: some View {
        Form {
            Section("Wähle deine Fächer") {
                ForEach(Subject.presetNames, id: \.self) { name in
                    Button { toggleSubject(name) } label: {
                        HStack {
                            Text(name).foregroundStyle(AppTheme.primaryText)
                            Spacer()
                            Image(systemName: selectedSubjects.contains(name) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(selectedSubjects.contains(name) ? AppTheme.accent : AppTheme.secondaryText)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
    }

    private var navigationButtons: some View {
        HStack {
            if step > 0 {
                Button("Zurück") { withAnimation { step -= 1 } }
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            Button(step < totalSteps - 1 ? "Weiter" : "Los geht's") {
                if step < totalSteps - 1 { withAnimation { step += 1 } }
                else { finishOnboarding() }
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
        }
    }

    private func toggleSubject(_ name: String) {
        if selectedSubjects.contains(name) { selectedSubjects.remove(name) }
        else { selectedSubjects.insert(name) }
    }

    private func finishOnboarding() {
        let subjects = selectedSubjects.isEmpty ? ["Mathematik", "Deutsch", "Englisch"] : Array(selectedSubjects).sorted()
        let goal = personalGoal.isEmpty ? "Mein Ziel: \(GradeCalculator.formatAverage(targetPoints)) Punkte" : personalGoal
        appState.completeOnboarding(
            bundesland: bundesland,
            schule: schule,
            jahrgangsstufe: jahrgangsstufe,
            schoolYear: schoolYear,
            targetPoints: targetPoints,
            personalGoal: goal,
            selectedSubjects: subjects
        )
    }
}
