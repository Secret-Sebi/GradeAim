import SwiftUI

private enum OnboardingStep: Hashable {
    case welcome
    case schoolType
    case bundesland
    case schoolModel
    case gradeLevel
    case school
    case goal
}

struct OnboardingView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.layoutContentWidth) private var layoutContentWidth

    @State private var step = 0
    @State private var bundesland: Bundesland = .bayern
    @State private var selectedSchoolType: SchoolType = .gymnasium
    @State private var schoolModel: SchoolModel = .g9
    @State private var gradeLevel: GradeLevelSelection = .regular(8)
    @State private var schoolSearch = ""
    @State private var selectedSchool = ""
    @State private var targetPoints = 12.0
    @State private var targetGrade = 2.0

    private var invertedTargetGradeBinding: Binding<Double> {
        Binding(
            get: { 7 - targetGrade },
            set: { targetGrade = 7 - $0 }
        )
    }

    private var isSchoolTypeSwitchFlow: Bool {
        appState.isSchoolTypeSwitchFlow
    }

    private var flowSteps: [OnboardingStep] {
        var steps: [OnboardingStep] = []
        if !isSchoolTypeSwitchFlow {
            steps.append(.welcome)
        }
        steps.append(.schoolType)
        steps.append(.bundesland)
        if selectedSchoolType == .gymnasium,
           SchoolSystemConfig.requiresModelSelection(for: bundesland) {
            steps.append(.schoolModel)
        }
        steps.append(contentsOf: [.gradeLevel, .school, .goal])
        return steps
    }

    private var onboardingContext: SchoolConfiguration.Context {
        SchoolConfiguration.Context(
            schoolType: selectedSchoolType,
            bundesland: bundesland,
            schoolModel: resolvedSchoolModel,
            gradeLevel: gradeLevel
        )
    }

    private var currentStep: OnboardingStep {
        flowSteps[min(step, flowSteps.count - 1)]
    }

    private var selectedMode: AppMode { gradeLevel.mode }
    private var activeScale: GradingScale { GradingScale.forMode(selectedMode) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                progressBar.padding(.horizontal).padding(.top, 8)

                TabView(selection: $step) {
                    ForEach(Array(flowSteps.enumerated()), id: \.offset) { index, flowStep in
                        stepContent(for: flowStep)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                navigationButtons.padding()
            }
            .background(AppTheme.screenBackground)
            .navigationBarHidden(true)
        }
        .preferredColorScheme(.dark)
        .onChange(of: selectedSchoolType) { _, newValue in
            selectedSchool = ""
            schoolSearch = ""
            if newValue == .realschule {
                gradeLevel = .regular(8)
                targetGrade = 2
            } else if case .regular = gradeLevel {
                gradeLevel = SchoolSystemConfig.gradeOptions(for: resolvedSchoolModel).first ?? .regular(5)
            }
        }
        .onChange(of: bundesland) { _, newValue in
            selectedSchool = ""
            schoolSearch = ""
            schoolModel = SchoolSystemConfig.defaultModel(for: newValue)
            if !SchoolSystemConfig.gradeOptions(for: schoolModel).contains(gradeLevel) {
                gradeLevel = SchoolSystemConfig.gradeOptions(for: schoolModel).first ?? .regular(5)
            }
        }
        .onChange(of: schoolModel) { _, newValue in
            if !SchoolSystemConfig.gradeOptions(for: newValue).contains(gradeLevel) {
                gradeLevel = SchoolSystemConfig.gradeOptions(for: newValue).first ?? .regular(5)
            }
        }
        .onChange(of: gradeLevel) { _, newValue in
            switch newValue {
            case .abitur:
                targetPoints = 12
            case .regular:
                targetGrade = 2
            }
        }
        .onAppear {
            guard isSchoolTypeSwitchFlow else { return }
            let profile = appState.profile
            selectedSchoolType = profile.schoolType
            bundesland = profile.bundesland
            schoolModel = profile.schoolModel
            gradeLevel = profile.gradeLevel
            selectedSchool = profile.schule
            schoolSearch = profile.schule
            if profile.mode == .abitur {
                targetPoints = profile.targetPoints
            } else {
                targetGrade = profile.targetPoints
            }
            step = 0
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.1)).frame(height: 4)
                Capsule()
                    .fill(AppTheme.accent)
                    .frame(
                        width: geo.size.width * CGFloat(step + 1) / CGFloat(max(flowSteps.count, 1)),
                        height: 4
                    )
            }
        }
        .frame(height: 4)
    }

    @ViewBuilder
    private func stepContent(for flowStep: OnboardingStep) -> some View {
        switch flowStep {
        case .welcome: welcomeStep
        case .schoolType: schoolTypeStep
        case .bundesland: bundeslandStep
        case .schoolModel: schoolModelStep
        case .gradeLevel: gradeLevelStep
        case .school: schoolStep
        case .goal: goalStep
        }
    }

    private var welcomeStep: some View {
        VStack(spacing: 24) {
            Spacer()
            GradeAimBrandLogo(maxWidth: min(layoutContentWidth - 48, 340))
            Text(appState.loc("onboarding.subtitle"))
                .font(.title3)
                .foregroundStyle(AppTheme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            TargetBoardView(
                current: nil,
                target: 15,
                showHitMark: false,
                showGoalZone: false,
                size: 140,
                showFloor: true
            )
            Spacer()
        }
    }

    private var schoolTypeStep: some View {
        ScrollView {
            VStack(spacing: 0) {
                if !isSchoolTypeSwitchFlow {
                    Spacer(minLength: 24)
                } else {
                    Spacer(minLength: 48)
                }

                VStack(alignment: .leading, spacing: 20) {
                    Text(appState.loc("onboarding.selectSchoolType"))
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.primaryText)

                    ForEach(SchoolType.allCases) { type in
                        Button {
                            selectedSchoolType = type
                        } label: {
                            HStack {
                                Text(type.localizedLabel(language: appState.language))
                                    .font(.headline)
                                    .foregroundStyle(AppTheme.primaryText)
                                Spacer()
                                if selectedSchoolType == type {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.accent)
                                }
                            }
                            .padding(.vertical, 18)
                            .padding(.horizontal, 16)
                            .background(Color.white.opacity(selectedSchoolType == type ? 0.12 : 0.06))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(
                                        selectedSchoolType == type ? AppTheme.accent.opacity(0.55) : AppTheme.cardBorder,
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)

                Spacer(minLength: 32)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 24)
        }
    }

    private var bundeslandStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(appState.loc("onboarding.selectState"))
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .padding(.top, 8)

                BundeslandSelectionGrid(selection: $bundesland)
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private var schoolModelStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(appState.loc("onboarding.selectSchoolModel"))
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .padding(.top, 8)

                ForEach(SchoolSystemConfig.availableModels(for: bundesland)) { model in
                    Button {
                        schoolModel = model
                    } label: {
                        HStack {
                            Text(model.localizedLabel(language: appState.language))
                                .font(.headline)
                                .foregroundStyle(AppTheme.primaryText)
                            Spacer()
                            if schoolModel == model {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(AppTheme.accent)
                            }
                        }
                        .padding()
                        .background(Color.white.opacity(schoolModel == model ? 0.12 : 0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private var gradeLevelStep: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(appState.loc("onboarding.selectGradeLevel"))
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .padding(.top, 8)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(SchoolConfiguration.gradeOptions(context: onboardingContext), id: \.self) { option in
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

    private var schoolStep: some View {
        SchoolSelectionPanel(
            bundesland: bundesland,
            schoolType: selectedSchoolType,
            schoolSearch: $schoolSearch,
            selectedSchool: $selectedSchool,
            title: appState.loc("onboarding.selectSchool"),
            onSelectSuggestion: { _ in
                advanceStep()
            }
        )
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(appState.loc("settings.personalGoal"))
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
            if step > 0 {
                Button(appState.loc("common.back")) { withAnimation { step -= 1 } }
                    .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            if currentStep == .school {
                if hasManualSchoolEntry {
                    Button(appState.loc("onboarding.continue")) { advanceStep() }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.accent)
                }
                Button(appState.loc("onboarding.skipSchool")) {
                    selectedSchool = ""
                    schoolSearch = ""
                    advanceStep()
                }
                .foregroundStyle(AppTheme.secondaryText)
            } else {
                Button(step < flowSteps.count - 1 ? appState.loc("onboarding.continue") : appState.loc("onboarding.start")) {
                    if step < flowSteps.count - 1 { advanceStep() }
                    else { finishOnboarding() }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.accent)
            }
        }
    }

    private var resolvedSchoolModel: SchoolModel {
        SchoolSystemConfig.requiresModelSelection(for: bundesland)
            ? schoolModel
            : SchoolSystemConfig.defaultModel(for: bundesland)
    }

    private var hasManualSchoolEntry: Bool {
        !effectiveSchoolName.isEmpty && selectedSchool.isEmpty
    }

    private var effectiveSchoolName: String {
        let trimmedSearch = schoolSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        if !selectedSchool.isEmpty { return selectedSchool }
        return trimmedSearch
    }

    private func advanceStep() {
        withAnimation { step += 1 }
    }

    private func finishOnboarding() {
        let mode = gradeLevel.mode
        let target = mode == .abitur ? targetPoints : targetGrade
        if isSchoolTypeSwitchFlow {
            appState.completeSchoolTypeSwitchFromOnboarding(
                bundesland: bundesland,
                schule: effectiveSchoolName,
                schoolType: selectedSchoolType,
                schoolModel: resolvedSchoolModel,
                gradeLevel: gradeLevel,
                targetPoints: target
            )
            return
        }
        appState.completeOnboarding(
            bundesland: bundesland,
            schule: effectiveSchoolName,
            mode: mode,
            schoolType: selectedSchoolType,
            schoolModel: resolvedSchoolModel,
            gradeLevel: gradeLevel,
            jahrgangsstufe: "Q1",
            schoolYear: UserProfile.currentSchoolYearLabel(),
            targetPoints: target,
            personalGoal: "",
            selectedSubjects: SchoolConfiguration.defaultOnboardingSubjects(context: onboardingContext),
            currentHalbjahr: 1
        )
    }
}
