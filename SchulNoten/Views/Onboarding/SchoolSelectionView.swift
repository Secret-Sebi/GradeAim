import SwiftUI

struct SchoolSelectionPanel: View {
    @Environment(AppState.self) private var appState
    let bundesland: Bundesland
    let schoolType: SchoolType
    @Binding var schoolSearch: String
    @Binding var selectedSchool: String
    var title: String
    var onSelectSuggestion: ((String) -> Void)? = nil

    var body: some View {
        let schools = SchoolDirectory.suggestions(
            query: schoolSearch,
            bundesland: bundesland,
            schoolType: schoolType
        )

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.title2.bold())
                    .foregroundStyle(AppTheme.primaryText)
                    .padding(.top, 8)

                TextField(appState.loc("onboarding.searchSchool"), text: $schoolSearch)
                    .textFieldStyle(.roundedBorder)
                    .autocorrectionDisabled()

                LazyVStack(spacing: 10) {
                    ForEach(schools, id: \.self) { school in
                        schoolSelectionBox(school)
                    }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
    }

    private func schoolSelectionBox(_ school: String) -> some View {
        let isSelected = selectedSchool == school
        return Button {
            selectedSchool = school
            schoolSearch = school
            onSelectSuggestion?(school)
        } label: {
            Text(school)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.leading)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
                .frame(maxWidth: .infinity, minHeight: 54, maxHeight: 54, alignment: .leading)
                .padding(.horizontal, 12)
                .foregroundStyle(isSelected ? AppTheme.primaryText : AppTheme.secondaryText)
                .background(
                    isSelected
                        ? Color(hex: "#3A3A3C") ?? Color.white.opacity(0.14)
                        : Color.white.opacity(0.06)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(hex: "#555555") ?? AppTheme.cardBorder, lineWidth: 1)
                    }
                }
        }
        .buttonStyle(.plain)
    }
}

struct SchoolSelectionSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var schoolSearch = ""
    @State private var selectedSchool = ""

    var body: some View {
        NavigationStack {
            SchoolSelectionPanel(
                bundesland: appState.profile.bundesland,
                schoolType: appState.profile.schoolType,
                schoolSearch: $schoolSearch,
                selectedSchool: $selectedSchool,
                title: appState.loc("onboarding.selectSchool")
            )
            .background(AppTheme.screenBackground)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(appState.loc("common.save")) {
                        let name = effectiveSchoolName
                        guard !name.isEmpty else { return }
                        appState.updateSchool(name)
                        dismiss()
                    }
                    .disabled(effectiveSchoolName.isEmpty)
                }
            }
            .onAppear {
                let current = appState.profile.schule.trimmingCharacters(in: .whitespacesAndNewlines)
                selectedSchool = current
                schoolSearch = current
            }
        }
        .preferredColorScheme(.dark)
    }

    private var effectiveSchoolName: String {
        let trimmedSearch = schoolSearch.trimmingCharacters(in: .whitespacesAndNewlines)
        if !selectedSchool.isEmpty { return selectedSchool }
        return trimmedSearch
    }
}
