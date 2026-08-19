import SwiftUI
import Charts

struct ForecastView: View {
    @Environment(AppState.self) private var appState
    @State private var selectedTab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Bereich", selection: $selectedTab) {
                    Text("Was brauche ich?").tag(0)
                    Text("Simulieren").tag(1)
                    Text("Zeugnis").tag(2)
                    Text("Halbjahre").tag(3)
                }
                .pickerStyle(.segmented)
                .padding()

                TabView(selection: $selectedTab) {
                    WhatGradeNeededView().tag(0)
                    SimulationView().tag(1)
                    ReportCardSimulationView().tag(2)
                    HalbjahrOverviewView().tag(3)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            }
            .background(AppTheme.screenBackground)
            .navigationTitle("Prognose")
        }
    }
}

struct WhatGradeNeededView: View {
    @Environment(AppState.self) private var appState
    @State private var targetPoints = 12.0
    @State private var remainingCount = 5

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Welche Punkte brauche ich?")
                        .font(.title2.bold())
                        .foregroundStyle(AppTheme.primaryText)

                    if let current = appState.overallAverage {
                        HStack {
                            Text("Aktueller Schnitt")
                            Spacer()
                            Text("\(GradeCalculator.formatAverage(current)) Pkt.")
                                .bold()
                                .foregroundStyle(AppTheme.pointColor(for: current))
                        }
                    }

                    VStack(alignment: .leading) {
                        Text("Ziel: \(GradeCalculator.formatAverage(targetPoints)) Punkte")
                        Slider(value: $targetPoints, in: 0...15, step: 0.5)
                    }

                    Stepper("Noch \(remainingCount) Leistungen", value: $remainingCount, in: 1...30)

                    let result = GradeCalculator.requiredFutureAverage(
                        currentGrades: appState.data.grades,
                        weights: appState.data.gradeTypeWeights,
                        targetAverage: targetPoints,
                        remainingCount: remainingCount
                    )
                    resultCard(result: result)
                }
                .darkCard()

                if !appState.data.subjects.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Pro Fach")
                            .font(.headline)
                            .foregroundStyle(AppTheme.primaryText)

                        ForEach(appState.data.subjects) { subject in
                            if let avg = appState.subjectAverage(for: subject) {
                                let target = subject.targetPoints ?? targetPoints
                                let result = GradeCalculator.requiredFutureAverageForSubject(
                                    subject: subject,
                                    grades: appState.data.grades,
                                    weights: appState.data.gradeTypeWeights,
                                    targetAverage: target
                                )
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Circle().fill(subject.color).frame(width: 8, height: 8)
                                        Text(subject.name).font(.subheadline.weight(.medium))
                                        Spacer()
                                        Text("\(GradeCalculator.formatAverage(avg)) Pkt.")
                                            .foregroundStyle(AppTheme.pointColor(for: avg))
                                    }
                                    Text(result.message)
                                        .font(.caption)
                                        .foregroundStyle(result.isAchievable ? AppTheme.secondaryText : AppTheme.warning)
                                }
                            }
                        }
                    }
                    .darkCard()
                }
            }
            .padding()
        }
        .onAppear { targetPoints = appState.profile.targetPoints }
    }

    @ViewBuilder
    private func resultCard(result: RequiredGradeResult) -> some View {
        VStack(spacing: 12) {
            Image(systemName: result.isAchievable ? "target" : "exclamationmark.triangle.fill")
                .font(.title)
                .foregroundStyle(result.isAchievable ? AppTheme.accent : AppTheme.warning)

            if let required = result.requiredAverage, result.isAchievable {
                Text(GradeCalculator.formatAverage(required))
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.pointColor(for: required))
                Text("Punkte Ø")
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)
            }

            Text(result.message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(AppTheme.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(result.isAchievable ? AppTheme.accent.opacity(0.1) : AppTheme.warning.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct SimulationEntry: Identifiable {
    let id = UUID()
    var subjectId: UUID
    var points: Int
    var type: GradeType
}

struct SimulationView: View {
    @Environment(AppState.self) private var appState
    @State private var entries: [SimulationEntry] = []

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Simuliere zukünftige Leistungen")
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(entries.indices, id: \.self) { index in
                    VStack(spacing: 8) {
                        Picker("Fach", selection: $entries[index].subjectId) {
                            ForEach(appState.data.subjects) { subject in
                                Text(subject.name).tag(subject.id)
                            }
                        }
                        Picker("Punkte", selection: $entries[index].points) {
                            ForEach(0...15, id: \.self) { p in
                                Text("\(p)").tag(p)
                            }
                        }
                        .pickerStyle(.segmented)
                        Picker("Art", selection: $entries[index].type) {
                            ForEach(GradeType.allCases) { t in
                                Text(t.rawValue).tag(t)
                            }
                        }
                    }
                    .darkCard()
                }

                Button {
                    if let first = appState.data.subjects.first {
                        entries.append(SimulationEntry(subjectId: first.id, points: 10, type: .klausur))
                    }
                } label: {
                    Label("Leistung hinzufügen", systemImage: "plus.circle.fill")
                }
                .disabled(appState.data.subjects.isEmpty)

                if !entries.isEmpty {
                    let simulated = entries.map {
                        Grade(subjectId: $0.subjectId, points: $0.points, type: $0.type)
                    }
                    let result = GradeCalculator.simulateMultipleGrades(
                        subjects: appState.data.subjects,
                        grades: appState.data.grades,
                        weights: appState.data.gradeTypeWeights,
                        simulatedGrades: simulated
                    )
                    VStack(spacing: 8) {
                        Text("Voraussichtlicher Schnitt")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        if let newAvg = result.newAverage {
                            Text("\(GradeCalculator.formatAverage(newAvg)) Pkt.")
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.pointColor(for: newAvg))
                        }
                        if let diff = result.difference {
                            Text(diff > 0 ? "+\(GradeCalculator.formatAverage(diff)) Punkte" : "\(GradeCalculator.formatAverage(diff)) Punkte")
                                .foregroundStyle(diff > 0 ? AppTheme.success : AppTheme.warning)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .darkCard()
                }
            }
            .padding()
        }
    }
}

struct ReportCardSimulationView: View {
    @Environment(AppState.self) private var appState
    @State private var simulatedAverages: [UUID: Double] = [:]

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Zeugnis-Simulation")
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text("Gib für jedes Fach einen möglichen Schnitt ein – deine echten Daten bleiben unverändert.")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)

                ForEach(appState.data.subjects) { subject in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Circle().fill(subject.color).frame(width: 10, height: 10)
                            Text(subject.name)
                            Spacer()
                            if let current = appState.subjectAverage(for: subject) {
                                Text("Aktuell: \(GradeCalculator.formatAverage(current))")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.secondaryText)
                            }
                        }
                        let binding = Binding(
                            get: { simulatedAverages[subject.id] ?? appState.subjectAverage(for: subject) ?? 8 },
                            set: { simulatedAverages[subject.id] = $0 }
                        )
                        Slider(value: binding, in: 0...15, step: 0.1)
                        Text("\(GradeCalculator.formatAverage(binding.wrappedValue)) Pkt.")
                            .font(.headline)
                            .foregroundStyle(AppTheme.pointColor(for: binding.wrappedValue))
                    }
                    .darkCard()
                }

                if let simulated = GradeCalculator.simulateReportCard(
                    subjects: appState.data.subjects,
                    simulatedSubjectAverages: simulatedAverages
                ) {
                    VStack(spacing: 8) {
                        Text("Simulierter Gesamtschnitt")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        Text("\(GradeCalculator.formatAverage(simulated)) Pkt.")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.pointColor(for: simulated))
                    }
                    .frame(maxWidth: .infinity)
                    .darkCard()
                }
            }
            .padding()
        }
        .onAppear {
            for subject in appState.data.subjects {
                if simulatedAverages[subject.id] == nil {
                    simulatedAverages[subject.id] = appState.subjectAverage(for: subject) ?? 8
                }
            }
        }
    }
}

struct HalbjahrOverviewView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if appState.data.halbjahre.count >= 2 {
                    Chart(appState.data.halbjahre.filter { $0.isCompleted }) { record in
                        if let achieved = record.achievedPoints {
                            LineMark(
                                x: .value("Halbjahr", record.title),
                                y: .value("Punkte", achieved)
                            )
                            .foregroundStyle(AppTheme.accent)
                            PointMark(
                                x: .value("Halbjahr", record.title),
                                y: .value("Punkte", achieved)
                            )
                            .foregroundStyle(AppTheme.accent)
                        }
                    }
                    .chartYScale(domain: 0...15)
                    .frame(height: 200)
                    .darkCard()
                }

                ForEach(appState.data.halbjahre) { record in
                    HalbjahrCard(record: record)
                }
            }
            .padding()
        }
        .background(AppTheme.screenBackground)
        .navigationTitle("Halbjahre")
    }
}

struct HalbjahrCard: View {
    @Environment(AppState.self) private var appState
    @State var record: HalbjahrRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(record.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.primaryText)
                Spacer()
                if record.isCompleted {
                    Image(systemName: record.achievedPoints ?? 0 >= record.targetPoints ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .foregroundStyle(record.achievedPoints ?? 0 >= record.targetPoints ? AppTheme.success : AppTheme.warning)
                }
            }

            HStack {
                Text("Ziel: \(GradeCalculator.formatAverage(record.targetPoints)) Pkt.")
                Spacer()
                if let achieved = record.achievedPoints {
                    Text("Erreicht: \(GradeCalculator.formatAverage(achieved)) Pkt.")
                        .foregroundStyle(AppTheme.pointColor(for: achieved))
                } else {
                    Text("Noch nicht abgeschlossen")
                        .foregroundStyle(AppTheme.secondaryText)
                }
            }
            .font(.subheadline)

            VStack(alignment: .leading) {
                Text("Ziel anpassen: \(GradeCalculator.formatAverage(record.targetPoints)) Pkt.")
                Slider(value: Binding(
                    get: { record.targetPoints },
                    set: { record.targetPoints = $0; appState.updateHalbjahr(record) }
                ), in: 0...15, step: 0.5)
            }

            if record.isCompleted, let achieved = record.achievedPoints {
                Text(GradeCalculator.halbjahrResultMessage(target: record.targetPoints, achieved: achieved))
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondaryText)

                if let analysis = GradeCalculator.halbjahrAnalysis(
                    record: record,
                    subjects: appState.data.subjects,
                    grades: appState.data.grades.filter { $0.halbjahr == record.id },
                    weights: appState.data.gradeTypeWeights
                ), achieved < record.targetPoints {
                    Text("Diese Fächer haben deinen Schnitt am stärksten beeinflusst:")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.primaryText)
                    ForEach(analysis.negativeSubjects.prefix(3), id: \.subject.id) { impact in
                        Text("\(impact.subject.name): \(GradeCalculator.formatAverage(impact.average)) Pkt.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.pointColor(for: impact.average))
                    }
                    if let rec = analysis.recommendation {
                        Text(rec)
                            .font(.caption)
                            .foregroundStyle(AppTheme.accent)
                            .padding(.top, 4)
                    }
                }
            } else {
                Button("Halbjahr abschließen") {
                    appState.completeHalbjahr(record.id)
                    if let updated = appState.data.halbjahre.first(where: { $0.id == record.id }) {
                        record = updated
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.accent)
            }
        }
        .darkCard()
    }
}
