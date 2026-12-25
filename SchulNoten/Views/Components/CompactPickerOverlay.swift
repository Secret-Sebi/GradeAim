import SwiftUI

struct CompactPickerOverlay: View {
    let title: String
    let options: [String]
    let selected: String?
    let onSelect: (String) -> Void
    let onDismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.2)
                .ignoresSafeArea()
                .onTapGesture { onDismiss() }

            VStack(spacing: 0) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.top, 10)
                    .padding(.bottom, 6)

                ForEach(options, id: \.self) { option in
                    Button {
                        onSelect(option)
                    } label: {
                        Text(option)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(DS.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(
                                option == selected
                                    ? Color.white.opacity(0.12)
                                    : Color.white.opacity(0.06)
                            )
                    }
                    .buttonStyle(.plain)

                    if option != options.last {
                        Divider().overlay(DS.border)
                    }
                }
            }
            .frame(width: 220)
            .background(DS.card)
            .clipShape(RoundedRectangle(cornerRadius: DS.radiusM))
            .overlay(RoundedRectangle(cornerRadius: DS.radiusM).stroke(DS.border))
            .shadow(color: .black.opacity(0.35), radius: 16, y: 8)
        }
    }
}
