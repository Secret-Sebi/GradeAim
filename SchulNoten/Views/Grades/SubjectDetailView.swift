import SwiftUI

struct SubjectDetailView: View {
    @Environment(AppState.self) private var appState
    @State var subject: Subject
    @State private var showAddGrade = false
    @State private var showEditSubject = false

    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Durchschnitt")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        if let avg = appState.subjectAverage(for: subject) {
                            Text("\(GradeCalculator.formatAverage(avg)) Pkt.")
                                .font(.largeTitle.bold())
                                .foregroundStyle(AppTheme.pointColor(for: avg))
                        } else {
                            Text("–").font(.largeTitle.bold()).foregroundStyle(AppTheme.secondaryText)
                        }
                    }
                    Spacer()
                    let target = subject.targetPoints ?? appState.profile.targetPoints
                    let result = GradeCalculator.requiredFutureAverageForSubject(
                        subject: subject,
                        grades: appState.data.grades,
                        weights: appState.data.gradeTypeWeights,
                        targetAverage: target
                    )
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Ziel: \(GradeCalculator.formatAverage(target)) Pkt.")
                            .font(.caption)
                            .foregroundStyle(AppTheme.secondaryText)
                        Text(result.message)
                            .font(.caption2)
                            .foregroundStyle(result.isAchievable ? AppTheme.secondaryText : AppTheme.warning)
                            .multilineTextAlignment(.trailing)
                    }
                    .frame(maxWidth: 200)
                }
                .listRowBackground(AppTheme.cardBackground)
            }

            Section("Geplante Leistungen") {
                ForEach($subject.plannedPerformances) { $planned in
                    Stepper(
                        "\(planned.type.rawValue): \(planned.count)",
                        value: $planned.count,
                        in: 0...10
                    )
                    .onChange(of: planned.count) { _, _ in appState.updateSubject(subject) }
                    .listRowBackground(AppTheme.cardBackground)
                }
            }

            Section("Leistungen") {
                let grades = appState.grades(for: subject)
                if grades.isEmpty {
                    Text("Noch keine Leistungen.").foregroundStyle(AppTheme.secondaryText)
                        .listRowBackground(AppTheme.cardBackground)
                } else {
                    ForEach(grades) { grade in
                        NavigationLink {
                            EditGradeView(grade: grade, subject: subject)
                        } label: {
                            GradeRow(grade: grade, subject: subject)
                        }
                        .listRowBackground(AppTheme.cardBackground)
                    }
                    .onDelete { offsets in
                        for index in offsets { appState.deleteGrade(grades[index]) }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.screenBackground)
        .navigationTitle(subject.name)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Leistung hinzufügen") { showAddGrade = true }
                    Button("Fach bearbeiten") { showEditSubject = true }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showAddGrade) { AddGradeView(preselectedSubject: subject) }
        .sheet(isPresented: $showEditSubject) { AddSubjectView(editingSubject: subject) }
    }
}
