import SwiftUI

struct AddGradeView: View {
    let subject: Subject
    var fixedType: GradeType?
    var editingGrade: Grade?

    var body: some View {
        PointSelectionSheet(
            subject: subject,
            editingGrade: editingGrade,
            gradeType: fixedType ?? editingGrade?.type ?? .test
        )
    }
}

struct EditGradeView: View {
    let grade: Grade
    let subject: Subject

    var body: some View {
        PointSelectionSheet(
            subject: subject,
            editingGrade: grade,
            gradeType: grade.type
        )
    }
}
