import SwiftUI

struct GradesListView: View {
    @Environment(AppState.self) private var appState
    @State private var showAddSubject = false
    @State private var showAddGrade = false
    @State private var showZeugnisScan = false

    var body: some View {
        NavigationStack {
            List {
                Section("Fächer") {
                    ForEach(appState.data.subjects) { subject in
                        NavigationLink {
                            SubjectDetailView(subject: subject)
                        } label: {
                            SubjectRow(
                                subject: subject,
                                average: appState.subjectAverage(for: subject),
                                showTarget: true,
                                target: subject.targetPoints ?? appState.profile.targetPoints
                            )
                        }
                        .listRowBackground(AppTheme.cardBackground)
                    }
                    .onDelete(perform: deleteSubjects)
                }

                Section("Alle Leistungen") {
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
            .navigationTitle("Noten")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showAddSubject = true } label: {
                        Image(systemName: "plus.rectangle.on.folder")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        Button { showZeugnisScan = true } label: {
                            Image(systemName: "doc.text.viewfinder")
                        }
                        Button { showAddGrade = true } label: {
                            Image(systemName: "plus")
                        }
                        .disabled(appState.data.subjects.isEmpty)
                    }
                }
            }
            .sheet(isPresented: $showAddSubject) { AddSubjectView() }
            .sheet(isPresented: $showAddGrade) { AddGradeView() }
            .sheet(isPresented: $showZeugnisScan) { ReportCardScanView() }
        }
    }

    private var sortedGrades: [Grade] {
        appState.data.grades.sorted { $0.date > $1.date }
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
                    Text(grade.type.rawValue)
                    Text("·")
                    Text(grade.date, style: .date)
                }
                .font(.caption)
                .foregroundStyle(AppTheme.secondaryText)
            }
            Spacer()
            PointBadge(points: grade.points)
        }
    }
}
