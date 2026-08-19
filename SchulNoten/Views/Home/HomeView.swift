import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    averageCard
                    goalCard
                    nextEventCard
                    goalValidationCard
                    halbjahrPreview
                    schoolYearCard
                }
                .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle("SchulNoten")
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
    }

    private var averageCard: some View {
        VStack(spacing: 8) {
            Text("AKTUELLER SCHNITT")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.2)

            if let avg = appState.overallAverage {
                Text(GradeCalculator.formatAverage(avg))
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.pointColor(for: avg))
                Text("Punkte")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            } else {
                Text("–")
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .darkCard()
    }

    private var goalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("MEIN ZIEL")
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.secondaryText)
                .tracking(1.2)

            Text("\(GradeCalculator.formatAverage(appState.profile.targetPoints)) Punkte")
                .font(.title.bold())
                .foregroundStyle(AppTheme.accent)

            if let avg = appState.overallAverage,
               let message = GradeCalculator.distanceToTarget(current: avg, target: appState.profile.targetPoints) {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .darkCard()
    }

    private var nextEventCard: some View {
        Group {
            if let event = appState.nextEvent {
                let subject = appState.data.subjects.first { $0.id == event.subjectId }
                VStack(alignment: .leading, spacing: 10) {
                    Text("NÄCHSTER TERMIN")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .tracking(1.2)

                    HStack(spacing: 10) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: event.colorHex) ?? DS.subjectColor(subject))
                            .frame(width: 4, height: 44)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(subject?.name ?? event.title)
                                .font(.headline)
                                .foregroundStyle(AppTheme.primaryText)
                            Text(appState.nextEventLabel(for: event))
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.secondaryText)
                            Text(event.kind.rawValue)
                                .font(.caption)
                                .foregroundStyle(DS.accent)
                        }
                    }
                }
                .darkCard()
            }
        }
    }

    private var goalValidationCard: some View {
        let result = GoalValidationService.validate(
            subjects: appState.data.subjects,
            grades: appState.data.grades,
            weights: appState.data.gradeTypeWeights,
            overallTarget: appState.profile.targetPoints
        )

        return Group {
            if !appState.data.subjects.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Ziel-Check")
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)

                    Text(result.message)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)

                    if let best = result.realisticBestCase,
                       let suggested = result.suggestedNewTarget,
                       best < appState.profile.targetPoints - 0.05 {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Dein Ziel ist aktuell nicht mehr erreichbar.")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(AppTheme.warning)
                            Text("Auf Grundlage deiner bisherigen Leistungen liegt dein realistischer Best-Case bei ca. \(GradeCalculator.formatAverage(best)) Punkten.")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondaryText)
                            Text("Neues realistisches Ziel: \(GradeCalculator.formatAverage(suggested))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(DS.accent)
                        }
                        .padding(.top, 4)
                    }
                }
                .darkCard()
            }
        }
    }

    private var halbjahrPreview: some View {
        NavigationLink {
            HalbjahrOverviewView()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Halbjahre")
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(AppTheme.secondaryText)
                }
                if let current = appState.data.halbjahre.first(where: { $0.id == appState.data.currentHalbjahr }) {
                    Text("\(current.title): Ziel \(GradeCalculator.formatAverage(current.targetPoints)) Pkt.")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .darkCard()
        }
        .buttonStyle(.plain)
    }

    private var schoolYearCard: some View {
        let info = appState.schoolYearInfo
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Schuljahr \(appState.profile.schoolYearLabel)")
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                Text(appState.profile.bundesland.gymnasiumModelLabel)
                    .font(.caption)
                    .foregroundStyle(AppTheme.accent)
            }
            ProgressView(value: info.progress).tint(AppTheme.accent)
            HStack {
                Text("\(info.percentComplete) % geschafft")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
                Spacer()
                Text("Noch \(info.daysRemaining) Tage")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }
        }
        .darkCard()
    }
}
