import SwiftUI

struct AddSubjectView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""

    private var existingSubjectNames: Set<String> {
        Set(appState.data.subjects.map { Subject.normalizedName($0.name) })
    }

    private var filteredSuggestions: [String] {
        Subject.suggestedNames.filter { suggestion in
            let key = Subject.normalizedName(suggestion)
            guard !existingSubjectNames.contains(key) else { return false }
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return true }
            return suggestion.localizedCaseInsensitiveContains(name)
        }
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        guard !trimmedName.isEmpty else { return false }
        return !existingSubjectNames.contains(Subject.normalizedName(trimmedName))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(appState.loc("home.whichSubject"))
                        .font(.headline)
                        .foregroundStyle(AppTheme.primaryText)

                    TextField(appState.loc("timetable.subjectName"), text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit {
                            if canSave { save(named: trimmedName) }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(AppTheme.cardBackground)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))

                    if !filteredSuggestions.isEmpty {
                        VStack(spacing: 8) {
                            ForEach(filteredSuggestions, id: \.self) { suggestion in
                                Button {
                                    save(named: suggestion)
                                } label: {
                                    HStack {
                                        Text(suggestion)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(AppTheme.primaryText)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 12)
                                    .background(AppTheme.cardBackground)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if !trimmedName.isEmpty && existingSubjectNames.contains(Subject.normalizedName(trimmedName)) {
                        Text(appState.loc("home.subjectExists"))
                            .font(.caption)
                            .foregroundStyle(AppTheme.danger)
                    }
                }
                .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(appState.loc("home.addSubjectTitle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(appState.loc("common.cancel")) { dismiss() } }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func save(named trimmed: String) {
        guard !trimmed.isEmpty else { return }
        guard !existingSubjectNames.contains(Subject.normalizedName(trimmed)) else { return }

        let subject = Subject(
            name: trimmed,
            plannedPerformances: Subject.defaultPlannedPerformances(for: trimmed)
        )
        appState.addSubject(subject)
        dismiss()
    }
}
