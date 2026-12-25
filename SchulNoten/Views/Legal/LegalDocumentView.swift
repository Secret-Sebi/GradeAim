import SwiftUI

struct LegalDocumentView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let document: LegalDocumentKind

    var body: some View {
        NavigationStack {
            ScrollView {
                Text(LegalDocumentContent.body(for: document, language: appState.language))
                    .font(.footnote)
                    .foregroundStyle(AppTheme.primaryText)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
            .background(AppTheme.screenBackground)
            .navigationTitle(LegalDocumentContent.title(for: document, language: appState.language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(appState.loc("common.close")) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}
