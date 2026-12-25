import SwiftUI

struct GradesListView: View {
    @Environment(AppState.self) private var appState
    @State private var showAddSubject = false
    @State private var showZeugnisScan = false
    @State private var warningSubject: Subject?

    var body: some View {
        NavigationStack {
            List {
                Section(appState.loc("settings.subjects")) {
                    ForEach(appState.data.subjects) { subject in
                        NavigationLink {
                            SubjectDetailView(subject: subject)
                        } label: {
                            SubjectRow(
                                subject: subject,
                                average: appState.subjectAverage(for: subject),
                                target: appState.subjectTarget(for: subject),
                                showWarning: !appState.isSubjectGoalReachable(subject),
                                onWarningTap: { warningSubject = subject }
                            )
                        }
                        .listRowBackground(AppTheme.cardBackground)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                    }
                    .onDelete(perform: deleteSubjects)
                }

                Section(appState.loc("settings.performances")) {
                    ForEach(sortedGrades) { grade in
                        if let subject = appState.data.subjects.first(where: { $0.id == grade.subjectId }) {
                            NavigationLink {
                                EditGradeView(grade: grade, subject: subject)
                            } label: {
                                GradeRow(grade: grade, subject: subject)
                            }
                            .listRowBackground(AppTheme.cardBackground)
                        }
                    }
                    .onDelete(perform: deleteGrades)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("grades.title"))
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showAddSubject = true } label: {
                        Image(systemName: "plus.rectangle.on.folder")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showZeugnisScan = true } label: {
                        Image(systemName: "doc.text.viewfinder")
                    }
                }
            }
            .sheet(isPresented: $showAddSubject) { AddSubjectView() }
            .sheet(isPresented: $showZeugnisScan) { ReportCardScanView() }
            .alert(
                warningSubject?.name ?? appState.loc("home.subject"),
                isPresented: Binding(
                    get: { warningSubject != nil },
                    set: { if !$0 { warningSubject = nil } }
                )
            ) {
                Button(appState.loc("common.ok"), role: .cancel) { warningSubject = nil }
            } message: {
                if let subject = warningSubject {
                    let target = appState.subjectTarget(for: subject)
                    Text(appState.loc("home.goalUnreachable", GradeCalculator.formatAverage(target)))
                }
            }
        }
    }

    private var sortedGrades: [Grade] {
        appState.data.grades
            .filter { ($0.halbjahr ?? appState.data.currentHalbjahr) == appState.data.currentHalbjahr }
            .sorted { $0.date > $1.date }
    }

    private func deleteSubjects(at offsets: IndexSet) {
        for index in offsets { appState.deleteSubject(appState.data.subjects[index]) }
    }

    private func deleteGrades(at offsets: IndexSet) {
        let grades = sortedGrades
        for index in offsets { appState.deleteGrade(grades[index]) }
    }
}

struct GradeRow: View {
    @Environment(AppState.self) private var appState
    let grade: Grade
    let subject: Subject

    var body: some View {
        HStack {
            Circle().fill(subject.color).frame(width: 10, height: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(subject.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(AppTheme.primaryText)
                HStack(spacing: 6) {
                    Text(grade.customTitle?.isEmpty == false ? grade.customTitle! : grade.type.localizedName(language: appState.language))
                    Text("·")
                    Text(grade.date, style: .date)
                }
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            if let points = grade.points {
                PointBadge(points: points)
            } else {
                Text("–")
                    .font(.headline.bold())
                    .foregroundStyle(AppTheme.secondaryText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
