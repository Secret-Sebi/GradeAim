import SwiftUI

struct AddGradeView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var preselectedSubject: Subject?

    @State private var selectedSubjectId: UUID?
    @State private var points = 10
    @State private var gradeType: GradeType = .test
    @State private var date = Date()
    @State private var halbjahr = 1

    var body: some View {
        NavigationStack {
            Form {
                Section("Fach") {
                    Picker("Fach", selection: $selectedSubjectId) {
                        ForEach(appState.data.subjects) { subject in
                            Text(subject.name).tag(Optional(subject.id))
                        }
                    }
                }

                Section("Punkte") {
                    Picker("Punkte", selection: $points) {
                        ForEach(0...15, id: \.self) { p in
                            Text("\(p) Punkte").tag(p)
                        }
                    }
                    .pickerStyle(.wheel)
                    .frame(height: 120)

                    Text("Ausgewählt: \(points) Punkte")
                        .font(.headline)
                        .foregroundStyle(AppTheme.pointColor(for: Double(points)))

                    Picker("Leistungsart", selection: $gradeType) {
                        ForEach(GradeType.allCases) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }

                    Picker("Halbjahr", selection: $halbjahr) {
                        ForEach(1...4, id: \.self) { h in
                            Text("\(h). Halbjahr").tag(h)
                        }
                    }

                    DatePicker("Datum", selection: $date, displayedComponents: .date)
                }

                if let subjectId = selectedSubjectId ?? preselectedSubject?.id {
                    let preview = Grade(subjectId: subjectId, points: points, type: gradeType, date: date, halbjahr: halbjahr)
                    let subjectResult = GradeCalculator.simulateSubjectGrade(
                        subjectId: subjectId,
                        subjects: appState.data.subjects,
                        grades: appState.data.grades,
                        weights: appState.data.gradeTypeWeights,
                        newGrade: preview
                    )
                    let overallResult = GradeCalculator.simulateNewGrade(
                        subjects: appState.data.subjects,
                        grades: appState.data.grades,
                        weights: appState.data.gradeTypeWeights,
                        newGrade: preview
                    )

                    Section("Auswirkung") {
                        if let newAvg = subjectResult.newAverage {
                            HStack {
                                Text("Neuer Fachschnitt")
                                Spacer()
                                Text("\(GradeCalculator.formatAverage(newAvg)) Pkt.")
                                    .bold()
                                    .foregroundStyle(AppTheme.pointColor(for: newAvg))
                            }
                        }
                        if let newOverall = overallResult.newAverage {
                            HStack {
                                Text("Neuer Gesamtschnitt")
                                Spacer()
                                Text("\(GradeCalculator.formatAverage(newOverall)) Pkt.")
                                    .bold()
                                    .foregroundStyle(AppTheme.pointColor(for: newOverall))
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.screenBackground)
            .navigationTitle("Leistung hinzufügen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { save() }
                        .disabled(selectedSubjectId == nil && preselectedSubject == nil)
                }
            }
            .onAppear {
                selectedSubjectId = preselectedSubject?.id ?? appState.data.subjects.first?.id
                halbjahr = appState.data.currentHalbjahr
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        guard let subjectId = selectedSubjectId ?? preselectedSubject?.id else { return }
        appState.addGrade(Grade(
            subjectId: subjectId,
            points: points,
            type: gradeType,
            date: date,
            halbjahr: halbjahr
        ))
        dismiss()
    }
}

struct EditGradeView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State var grade: Grade
    let subject: Subject

    @State private var points: Int
    @State private var gradeType: GradeType
    @State private var date: Date
    @State private var halbjahr: Int

    init(grade: Grade, subject: Subject) {
        self.grade = grade
        self.subject = subject
        _points = State(initialValue: grade.points)
        _gradeType = State(initialValue: grade.type)
        _date = State(initialValue: grade.date)
        _halbjahr = State(initialValue: grade.halbjahr ?? 1)
    }

    var body: some View {
        Form {
            Section("Fach") {
                HStack {
                    Circle().fill(subject.color).frame(width: 10, height: 10)
                    Text(subject.name)
                }
            }

            Section("Punkte") {
                Picker("Punkte", selection: $points) {
                    ForEach(0...15, id: \.self) { p in
                        Text("\(p) Punkte").tag(p)
                    }
                }
                Picker("Leistungsart", selection: $gradeType) {
                    ForEach(GradeType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                Picker("Halbjahr", selection: $halbjahr) {
                    ForEach(1...4, id: \.self) { h in
                        Text("\(h). Halbjahr").tag(h)
                    }
                }
                DatePicker("Datum", selection: $date, displayedComponents: .date)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.screenBackground)
        .navigationTitle("Leistung bearbeiten")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Speichern") {
                    grade.points = points
                    grade.type = gradeType
                    grade.date = date
                    grade.halbjahr = halbjahr
                    appState.updateGrade(grade)
                    dismiss()
                }
            }
        }
    }
}
