import SwiftUI

struct CompactAddEventOverlay: View {
    @Environment(AppState.self) private var appState
    @Binding var isPresented: Bool

    let preselectedDate: Date

    @State private var selectedSubjectId: UUID?
    @State private var kind: CalendarEventKind = .klausur
    @State private var notes = ""

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }

            VStack(spacing: DS.spacingM) {
                Text("Termin hinzufügen")
                    .font(.headline)
                    .foregroundStyle(DS.textPrimary)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Fach").font(.caption).foregroundStyle(DS.textSecondary)
                    Picker("Fach", selection: $selectedSubjectId) {
                        Text("Bitte wählen").tag(Optional<UUID>.none)
                        ForEach(appState.data.subjects) { subject in
                            Text(subject.name).tag(Optional(subject.id))
                        }
                    }
                    .pickerStyle(.menu)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Leistungserhebung").font(.caption).foregroundStyle(DS.textSecondary)
                    Picker("Art", selection: $kind) {
                        ForEach(CalendarEventKind.allCases) { k in
                            Text(k.rawValue).tag(k)
                        }
                    }
                    .pickerStyle(.menu)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Notizen (optional)").font(.caption).foregroundStyle(DS.textSecondary)
                    TextField("Notizen", text: $notes)
                        .textFieldStyle(.roundedBorder)
                }

                HStack(spacing: 12) {
                    Button("Abbrechen") { isPresented = false }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))

                    Button("Speichern") { save() }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(DS.accent)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))
                        .disabled(selectedSubjectId == nil)
                }
            }
            .padding(DS.spacingM)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: DS.radiusL))
            .overlay(RoundedRectangle(cornerRadius: DS.radiusL).stroke(DS.border))
            .padding(.horizontal, 24)
            .frame(maxHeight: UIScreen.main.bounds.height * 0.35)
        }
        .onAppear {
            selectedSubjectId = appState.data.subjects.first?.id
        }
    }

    private func save() {
        guard let subjectId = selectedSubjectId,
              let subject = appState.data.subjects.first(where: { $0.id == subjectId }) else { return }

        let title = notes.isEmpty ? "\(subject.name) – \(kind.rawValue)" : "\(subject.name) – \(kind.rawValue)"
        appState.addEvent(CalendarEvent(
            title: title,
            subjectId: subjectId,
            date: preselectedDate,
            colorHex: subject.colorHex,
            notes: notes,
            kind: kind,
            hasSpecificTime: false
        ))
        isPresented = false
    }
}
