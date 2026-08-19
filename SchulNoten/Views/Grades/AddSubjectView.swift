import SwiftUI

struct AddSubjectView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var editingSubject: Subject?

    @State private var name = ""
    @State private var colorHex = Subject.randomColorHex()
    @State private var targetPoints: Double = 12
    @State private var hasTarget = false
    @State private var plannedPerformances: [PlannedPerformance] = Subject.defaultPlannedPerformances()

    private var isEditing: Bool { editingSubject != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Fach") {
                    TextField("Name", text: $name)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(Subject.presetColors, id: \.self) { hex in
                            Circle()
                                .fill(Color(hex: hex) ?? .blue)
                                .frame(width: 32, height: 32)
                                .overlay {
                                    if colorHex == hex {
                                        Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(.white)
                                    }
                                }
                                .onTapGesture { colorHex = hex }
                        }
                    }
                }

                Section("Fachziel") {
                    Toggle("Eigenes Fachziel", isOn: $hasTarget)
                    if hasTarget {
                        VStack(alignment: .leading) {
                            Text("Ziel: \(GradeCalculator.formatAverage(targetPoints)) Punkte")
                            Slider(value: $targetPoints, in: 0...15, step: 0.5)
                        }
                    }
                }

                Section("Geplante Leistungen") {
                    ForEach($plannedPerformances) { $planned in
                        Stepper("\(planned.type.rawValue): \(planned.count)", value: $planned.count, in: 0...10)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.screenBackground)
            .navigationTitle(isEditing ? "Fach bearbeiten" : "Fach hinzufügen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Abbrechen") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Speichern") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let subject = editingSubject {
                    name = subject.name
                    colorHex = subject.colorHex
                    plannedPerformances = subject.plannedPerformances
                    if let target = subject.targetPoints {
                        hasTarget = true
                        targetPoints = target
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        if var existing = editingSubject {
            existing.name = trimmed
            existing.colorHex = colorHex
            existing.plannedPerformances = plannedPerformances
            existing.targetPoints = hasTarget ? targetPoints : nil
            appState.updateSubject(existing)
        } else {
            appState.addSubject(Subject(
                name: trimmed,
                colorHex: colorHex,
                targetPoints: hasTarget ? targetPoints : nil,
                plannedPerformances: plannedPerformances
            ))
        }
        dismiss()
    }
}
