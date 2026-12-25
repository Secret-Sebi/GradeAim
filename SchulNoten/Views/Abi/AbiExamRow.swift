import SwiftUI

struct AbiExamRow: View {
    @Environment(AppState.self) private var appState

    let slot: AbiExamSlot
    let rules: AbiRulesConfiguration
    var onSelectSubject: () -> Void
    var onSelectPoints: () -> Void
    var onDelete: () -> Void

    @State private var offset: CGFloat = 0
    @State private var suppressTap = false

    private let deleteWidth: CGFloat = 72

    private var subject: Subject? {
        slot.subjectId.flatMap { id in appState.data.subjects.first { $0.id == id } }
    }

    private var regularExams: [AbiExamSlot] {
        AbiCalculator.regularExams(from: appState.data.abiExams)
    }

    var body: some View {
        if slot.hasSubject {
            filledRow
        } else {
            emptyRow
        }
    }

    private var emptyRow: some View {
        Button(action: onSelectSubject) {
            HStack {
                Text(appState.loc("abi.chooseSubject"))
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondaryText)
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 12)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
        }
        .buttonStyle(.plain)
    }

    private var filledRow: some View {
        ZStack(alignment: .trailing) {
            Button(action: onDelete) {
                Image(systemName: "trash.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: deleteWidth)
                    .frame(maxHeight: .infinity)
                    .background(AppTheme.danger)
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                Text(subject?.name ?? appState.loc("home.subject"))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(AppTheme.primaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)

                formatBox
                    .frame(width: 34, alignment: .center)

                pointsBox
                    .frame(width: 52, height: 40, alignment: .center)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(AppTheme.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(AppTheme.cardBorder))
            .offset(x: offset)
            .gesture(swipeGesture)
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var formatBox: some View {
        Menu {
            if rules.canAssign(.schriftlich, to: slot, in: regularExams)
                || slot.format == .schriftlich {
                Button(appState.loc("abi.written")) {
                    updateFormat(.schriftlich)
                }
            }
            if rules.canAssign(.muendlich, to: slot, in: regularExams)
                || slot.format == .muendlich {
                Button(appState.loc("abi.oral")) {
                    updateFormat(.muendlich)
                }
            }
        } label: {
            typeBadgeText(slot.format?.shortLabel ?? "–")
        }
    }

    private func typeBadgeText(_ label: String) -> some View {
        Text(label)
            .font(.caption.bold())
            .foregroundStyle(AppTheme.secondaryText)
            .frame(width: 34, height: 34)
            .background(Color.white.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(AppTheme.cardBorder, lineWidth: 1)
            )
    }

    private var pointsBox: some View {
        Button(action: onSelectPoints) {
            pointsBadge
        }
        .buttonStyle(.plain)
        .disabled(suppressTap)
    }

    @ViewBuilder
    private var pointsBadge: some View {
        Group {
            if let points = slot.points, !slot.isUngraded {
                Text("\(points)")
                    .font(.headline.bold())
                    .monospacedDigit()
                    .minimumScaleFactor(0.75)
                    .lineLimit(1)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(AppTheme.abiPointBadgeBackground(points: points, cornerRadius: 8))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .shadow(color: AppTheme.abiPointBadgeShadowColor(for: points), radius: 8)
            } else if slot.isUngraded {
                Text("/")
                    .font(.headline.bold())
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppTheme.cardBorder, lineWidth: 1)
                    )
            } else {
                Text("– –")
                    .font(.headline)
                    .foregroundStyle(AppTheme.secondaryText)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .frame(width: 52, height: 40)
    }

    private func updateFormat(_ format: AbiExamFormat) {
        var updated = slot
        updated.format = format
        appState.updateAbiExam(updated)
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local)
            .onChanged { value in
                let horizontal = abs(value.translation.width)
                let vertical = abs(value.translation.height)
                guard horizontal > vertical else { return }

                suppressTap = true
                if value.translation.width < 0 {
                    offset = max(value.translation.width, -deleteWidth)
                } else if offset < 0 {
                    offset = min(0, offset + value.translation.width)
                }
            }
            .onEnded { value in
                let horizontal = abs(value.translation.width)
                let vertical = abs(value.translation.height)

                defer {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        suppressTap = false
                    }
                }

                guard horizontal > vertical else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    return
                }

                if value.translation.width < -deleteWidth * 0.45
                    || value.predictedEndTranslation.width < -deleteWidth {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    onDelete()
                } else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                }
            }
    }
}
