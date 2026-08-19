import SwiftUI

enum DS {
    static let radiusS: CGFloat = 10
    static let radiusM: CGFloat = 16
    static let radiusL: CGFloat = 22
    static let spacingS: CGFloat = 8
    static let spacingM: CGFloat = 16
    static let spacingL: CGFloat = 24

    static let bg = AppTheme.screenBackground
    static let card = AppTheme.cardBackground
    static let border = AppTheme.cardBorder
    static let textPrimary = AppTheme.primaryText
    static let textSecondary = AppTheme.secondaryText
    static let accent = AppTheme.accent
    static let warning = AppTheme.warning

    static func subjectColor(_ subject: Subject?) -> Color {
        subject?.color ?? accent
    }
}

struct DSCard<Content: View>: View {
  @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(DS.spacingM)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
            .overlay(RoundedRectangle(cornerRadius: DS.radiusM).stroke(DS.border, lineWidth: 1))
    }
}

struct DSPrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(DS.accent.opacity(configuration.isPressed ? 0.8 : 1))
            .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct DSSegmentPicker<T: Hashable & CaseIterable & Identifiable>: View where T.AllCases: RandomAccessCollection, T: RawRepresentable, T.RawValue == String {
    @Binding var selection: T
    let options: [T]

    init(selection: Binding<T>, options: [T]? = nil) {
        _selection = selection
        self.options = options ?? Array(T.allCases)
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                Button {
                    withAnimation(.spring(response: 0.3)) { selection = option }
                } label: {
                    Text(option.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selection == option ? .white : DS.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selection == option ? DS.accent : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: DS.radiusS))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
    }
}
