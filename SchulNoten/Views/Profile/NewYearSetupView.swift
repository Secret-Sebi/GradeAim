import SwiftUI

struct NewYearSetupView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth

    @State private var step = 0
    @State private var gradeLevel: GradeLevelSelection = .regular(5)
    @State private var targetPoints = 12.0
    @State private var targetGrade = 2.0

    private var invertedTargetGradeBinding: Binding<Double> {
        Binding(
            get: { 7 - targetGrade },
            set: { targetGrade = 7 - $0 }
        )
    }

    private var isGoalOnlySetup: Bool {
        appState.data.pendingSetupKind == .modeSwitchGoalOnly
    }

    private var selectedMode: AppMode { gradeLevel.mode }
    private var activeScale: GradingScale { GradingScale.forMode(selectedMode) }
    private var resolvedSchoolModel: SchoolModel { appState.profile.schoolModel }
    private var totalSteps: Int { isGoalOnlySetup ? 1 : 2 }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressBar.padding(.horizontal).padding(.top, 8)
                if isGoalOnlySetup {
                    goalStep
                } else {
                    TabView(selection: $step) {
                        gradeLevelStep.tag(0)
                        goalStep.tag(1)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                }
                navigationButtons.padding()
            }
            .background(AppTheme.screenBackground)
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            if let pending = appState.data.pendingSetupGradeLevel {
                gradeLevel = pending
            }
            if isGoalOnlySetup {
                step = 0
            }
            switch gradeLevel.mode {
            case .abitur:
                targetPoints = 12
            case .regular:
                targetGrade = 2
            }
        }
        .onChange(of: gradeLevel) { _, newValue in
            guard !isGoalOnlySetup else { return }
            switch newValue {
            case .abitur:
                targetPoints = 12
            case .regular:
                targetGrade = 2
            }
        }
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

    private var gradeLevelStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(appState.loc("schoolYear.newYearTitle"))
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .padding(.top, 8)

                Text(appState.loc("onboarding.selectGradeLevel"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(SchoolConfiguration.gradeOptions(context: appState.schoolContext), id: \.self) { option in
                        Button {
                            gradeLevel = option
                        } label: {
                            Text(option.localizedLabel(language: appState.language))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(gradeLevel == option ? AppTheme.primaryText : AppTheme.secondaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.white.opacity(gradeLevel == option ? 0.14 : 0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(gradeLevel == option ? AppTheme.accent : AppTheme.cardBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private var goalStepTitle: String {
        if isGoalOnlySetup {
            return selectedMode == .abitur
                ? appState.loc("schoolYear.modeSwitchAbiturGoalTitle")
                : appState.loc("schoolYear.modeSwitchRegularGoalTitle")
        }
        return appState.loc("schoolYear.newYearGoalTitle")
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(goalStepTitle)
                .font(.title2.bold())
                .foregroundStyle(AppTheme.primaryText)
                .padding(.top, 8)

            if selectedMode == .abitur {
                Text(appState.loc("onboarding.target", GradeCalculator.formatAverage(targetPoints)))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.pointColor(for: targetPoints))

                Slider(value: $targetPoints, in: 0...15, step: 0.5)
                    .tint(AppTheme.pointColor(for: targetPoints))
            } else {
                Text(appState.loc("onboarding.targetGrade", activeScale.formatAverage(targetGrade)))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(AppTheme.scoreColor(for: targetGrade, scale: activeScale))

                Slider(value: invertedTargetGradeBinding, in: 1...6, step: 0.5)
                    .tint(AppTheme.scoreColor(for: targetGrade, scale: activeScale))
            }

            Text(appState.loc("onboarding.targetHint"))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)

            Spacer()
        }
        .padding(.horizontal)
    }

    private var navigationButtons: some View {
        HStack {
            if !isGoalOnlySetup && step > 0 {
                Button(appState.loc("common.back")) {
                    withAnimation { step -= 1 }
                }
                .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            Button(finishButtonTitle) {
                if isGoalOnlySetup || step == 1 {
                    finishSetup()
                } else {
                    withAnimation { step += 1 }
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.accent)
        }
    }

    private var finishButtonTitle: String {
        if isGoalOnlySetup {
            return appState.loc("schoolYear.activateGradeLevel")
        }
        return step == 1 ? appState.loc("schoolYear.startNewYear") : appState.loc("onboarding.continue")
    }

    private func finishSetup() {
        let target = selectedMode == .abitur ? targetPoints : targetGrade
        if isGoalOnlySetup {
            appState.completeModeSwitchSetup(gradeLevel: gradeLevel, targetPoints: target)
        } else {
            appState.completeNewYearSetup(gradeLevel: gradeLevel, targetPoints: target)
        }
    }
}

struct ChangeGradeLevelSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var selectedLevel: GradeLevelSelection

    let onSelect: (GradeLevelSelection) -> Void

    init(onSelect: @escaping (GradeLevelSelection) -> Void) {
        self.onSelect = onSelect
        _selectedLevel = State(initialValue: .regular(5))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(SchoolConfiguration.gradeOptions(context: appState.schoolContext), id: \.self) { option in
                        Button {
                            selectedLevel = option
                        } label: {
                            Text(option.localizedLabel(language: appState.language))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(selectedLevel == option ? AppTheme.primaryText : AppTheme.secondaryText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.white.opacity(selectedLevel == option ? 0.14 : 0.06))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(selectedLevel == option ? AppTheme.accent : AppTheme.cardBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("schoolYear.changeGrade"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.save")) {
                        onSelect(selectedLevel)
                        dismiss()
                    }
                    .disabled(selectedLevel == appState.profile.gradeLevel)
                }
            }
            .onAppear {
                selectedLevel = appState.profile.gradeLevel
            }
        }
        .preferredColorScheme(.dark)
    }
}

#if DEBUG
#Preview("New Year Setup") {
    NewYearSetupView()
        .environment({
            let state = AppState.previewSample
            state.data.needsNewYearSetup = true
            state.data.pendingSetupGradeLevel = .regular(6)
            return state
        }())
}
#endif
