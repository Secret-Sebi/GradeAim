import SwiftUI

struct ArchivedYearBanner: View {
    @Environment(AppState.self) private var appState
    @State private var showReturnConfirmation = false
    @State private var showCloseConfirmation = false

    private var archiveTitle: String {
        appState.viewingArchivedYear?.displayTitle
            ?? appState.profile.gradeLevel.localizedLabel(language: appState.language)
    }

    private var needsReclose: Bool {
        appState.viewingArchivedYear?.isClosed == false
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.loc("schoolYear.viewingArchive"))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.secondaryText)
                        .tracking(0.8)
                    Text(archiveTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.primaryText)
                }

                Spacer()

                Button(appState.loc("schoolYear.returnToCurrent")) {
                    showReturnConfirmation = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.glowAccent)
                .buttonStyle(.plain)
            }

            if needsReclose {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(AppTheme.warning)
                    Text(appState.loc("schoolYear.archiveNeedsClose"))
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondaryText)
                    Spacer()
                    Button(appState.loc("schoolYear.closeArchiveYear")) {
                        showCloseConfirmation = true
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(AppTheme.cardBackground.opacity(0.95))
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundStyle(AppTheme.cardBorder),
            alignment: .bottom
        )
        .alert(appState.loc("schoolYear.returnConfirmTitle"), isPresented: $showReturnConfirmation) {
            Button(appState.loc("common.cancel"), role: .cancel) {}
            Button(appState.loc("schoolYear.returnToCurrent")) {
                appState.returnToCurrentSchoolYear()
            }
        } message: {
            Text(appState.loc("schoolYear.returnConfirmMessage"))
        }
        .alert(appState.loc("schoolYear.closeConfirmTitle"), isPresented: $showCloseConfirmation) {
            Button(appState.loc("common.cancel"), role: .cancel) {}
            Button(appState.loc("schoolYear.closeArchiveYear")) {
                appState.closeViewingArchivedSchoolYear()
            }
        } message: {
            Text(appState.loc("schoolYear.closeConfirmMessage"))
        }
    }
}

#if DEBUG
#Preview("Archived Banner") {
    ArchivedYearBanner()
        .environment(AppState.previewSample)
        .preferredColorScheme(.dark)
}
#endif
