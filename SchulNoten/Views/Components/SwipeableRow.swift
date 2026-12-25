import SwiftUI

struct SwipeableRow<Content: View>: View {
    let onDelete: () -> Void
    var deleteOnFullSwipe: Bool = true
    var deleteOnSwipe: Bool = false
    @ViewBuilder let content: () -> Content

    @State private var offset: CGFloat = 0
    @State private var suppressTap = false
    @State private var isHorizontalSwipe: Bool?

    private let deleteWidth: CGFloat = 72
    private let directionLockThreshold: CGFloat = 18
    private let horizontalDominanceRatio: CGFloat = 2.0

    var body: some View {
        ZStack(alignment: .trailing) {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppTheme.cardBackground)
                .offset(x: offset)
                .contentShape(Rectangle())
                .gesture(swipeGesture)

            if !deleteOnSwipe, offset < 0 {
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    onDelete()
                } label: {
                    Image(systemName: "trash.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: deleteWidth)
                        .frame(maxHeight: .infinity)
                        .background(AppTheme.danger)
                }
                .buttonStyle(.plain)
                .frame(width: deleteWidth)
                .zIndex(1)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local)
            .onChanged { value in
                let horizontal = abs(value.translation.width)
                let vertical = abs(value.translation.height)

                if isHorizontalSwipe == nil {
                    guard horizontal > directionLockThreshold || vertical > directionLockThreshold else { return }
                    isHorizontalSwipe = horizontal > vertical * horizontalDominanceRatio
                }

                guard isHorizontalSwipe == true else { return }
                guard horizontal > vertical else { return }

                suppressTap = true
                if value.translation.width < 0 {
                    let limit = deleteOnSwipe ? -deleteWidth * 1.1 : -deleteWidth
                    offset = max(value.translation.width, limit)
                } else if offset < 0 {
                    offset = min(0, offset + value.translation.width)
                }
            }
            .onEnded { value in
                let horizontal = abs(value.translation.width)
                let vertical = abs(value.translation.height)

                defer {
                    isHorizontalSwipe = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                        suppressTap = false
                    }
                }

                guard isHorizontalSwipe == true, horizontal > vertical * horizontalDominanceRatio else {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    return
                }

                if deleteOnSwipe {
                    if value.translation.width < -deleteWidth * 0.35 || offset <= -deleteWidth * 0.45 {
                        onDelete()
                    }
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                        offset = 0
                    }
                    return
                }

                withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                    if value.translation.width < -deleteWidth * 0.45 || offset <= -deleteWidth * 0.75 {
                        if deleteOnFullSwipe, value.predictedEndTranslation.width < -deleteWidth * 1.2 {
                            onDelete()
                            offset = 0
                        } else {
                            offset = -deleteWidth
                        }
                    } else {
                        offset = 0
                    }
                }
            }
    }
}
