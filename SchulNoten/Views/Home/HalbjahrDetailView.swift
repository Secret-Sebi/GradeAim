import SwiftUI

struct HalbjahrDetailView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.layoutContentWidth) private var layoutContentWidth

    let record: HalbjahrRecord

    private var achieved: Double? { record.achievedPoints }
    private var computedTarget: Double {
        appState.computedOverallTarget(for: record.id)
    }

    private var goalMet: Bool {
        guard let achieved else { return false }
        return GradeCalculator.isGoalReached(current: achieved, target: computedTarget)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    readOnlyBanner
                    targetBoardSection
                    summaryCard
                    subjectsCard
                }
                .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(record.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.close")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var readOnlyBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
            Text(appState.loc("halbjahr.readOnly"))
                .font(.subheadline.weight(.semibold))
        }
        .foregroundStyle(AppTheme.secondaryText)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppTheme.cardBackground.opacity(0.8))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var targetBoardSection: some View {
        VStack(spacing: 10) {
            Text(appState.loc("home.overallAverage"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.1)
                .frame(maxWidth: .infinity, alignment: .leading)

            GeometryReader { geo in
                let boardSize = geo.size.width
                VStack(spacing: 0) {
                    TargetBoardView(
                        current: achieved,
                        target: computedTarget,
                        hitMarkKey: "halbjahr.\(record.id)",
                        goalColor: AppTheme.pointColor(for: computedTarget),
                        size: boardSize
                    )
                    .frame(maxWidth: .infinity)

                    Spacer(minLength: 22)

                    HStack(alignment: .top, spacing: 12) {
                        halbjahrScoreLabel(
                            title: appState.loc("halbjahr.overallAverage"),
                            value: achieved.map { GradeCalculator.formatScoreDisplay($0) } ?? "–",
                            color: achieved.map { AppTheme.pointColor(for: $0) } ?? AppTheme.secondaryText,
                            alignment: .leading
                        )

                        Spacer(minLength: 12)

                        halbjahrScoreLabel(
                            title: appState.loc("halbjahr.targetAverage"),
                            value: GradeCalculator.formatScoreDisplay(computedTarget),
                            color: AppTheme.pointColor(for: computedTarget),
                            alignment: .trailing
                        )
                    }
                }
                .frame(width: geo.size.width, height: boardSize + 96, alignment: .top)
            }
            .frame(height: layoutContentWidth * 0.82)
        }
        .darkCard()
    }

    private func halbjahrScoreLabel(
        title: String,
        value: String,
        color: Color,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
            Text(value == "–" ? "–" : value)
                .font(.title3.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppTheme.cardBackground.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(AppTheme.cardBorder.opacity(0.6), lineWidth: 0.5)
        )
    }

    private var summaryCard: some View {
        VStack(spacing: 12) {
            if goalMet {
                Label(appState.loc("halbjahr.goalReached"), systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(hex: "#FFD700") ?? .yellow)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Text(record.statusText(language: appState.language))
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .darkCard()
    }

    private var subjectsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(appState.loc("halbjahr.subjects"))
                .font(.headline)

            ForEach(appState.data.subjects) { subject in
                let avg = appState.subjectAverage(for: subject, halbjahr: record.id)
                let target = appState.subjectTarget(for: subject, halbjahr: record.id)

                NavigationLink {
                    SubjectDetailView(subject: subject, viewingHalbjahr: record.id)
                } label: {
                    HStack {
                        Circle().fill(subject.color).frame(width: 10, height: 10)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(subject.name)
                                .foregroundStyle(AppTheme.primaryText)
                            Text(appState.loc("halbjahr.subjectGoal", GradeCalculator.formatAverage(target)))
                                .font(.caption2)
                                .foregroundStyle(AppTheme.secondaryText)
                        }
                        Spacer()
                        Text(avg.map { appState.loc("onboarding.pointsShort", Int(GradeCalculator.roundPointsForDisplay($0))) } ?? "–")
                            .foregroundStyle(avg.map { AppTheme.pointColor(for: $0) } ?? AppTheme.secondaryText)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(AppTheme.secondaryText)
                    }
                    .font(.subheadline)
                }
                .buttonStyle(.plain)
            }
        }
        .darkCard()
    }
}
