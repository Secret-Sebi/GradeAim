import SwiftUI

enum HintAnchor: Hashable {
    case homeAverage
    case homeTarget
    case homeSubjectGrade
    case addSubject
    case subjectGoal
    case calendarDay
}

enum HintBubbleSide {
    case above
    case below
    case leading
}

struct HintAnchorKey: PreferenceKey {
    static var defaultValue: [HintAnchor: Anchor<CGRect>] = [:]

    static func reduce(value: inout [HintAnchor: Anchor<CGRect>], nextValue: () -> [HintAnchor: Anchor<CGRect>]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

extension View {
    func hintAnchor(_ anchor: HintAnchor) -> some View {
        anchorPreference(key: HintAnchorKey.self, value: .bounds) { [anchor: $0] }
    }
}

struct OptionalCalendarHintAnchor: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.hintAnchor(.calendarDay)
        } else {
            content
        }
    }
}

struct OptionalHintAnchor: ViewModifier {
    let enabled: Bool
    let anchor: HintAnchor

    func body(content: Content) -> some View {
        if enabled {
            content.hintAnchor(anchor)
        } else {
            content
        }
    }
}

struct HintBubbleItem {
    let step: TutorialStep
    let sequence: [TutorialStep]
    let anchor: HintAnchor
    let side: HintBubbleSide
}

/// Draws one real speech bubble next to the control named by the current hint.
struct HintBubbleLayer: View {
    @Environment(AppState.self) private var appState
    @AppStorage(TutorialStore.previewKey) private var previewGeneration = 0
    let anchors: [HintAnchor: Anchor<CGRect>]
    let items: [HintBubbleItem]
    var onDismiss: ((TutorialStep) -> Void)? = nil

    @State private var refreshID = 0

    var body: some View {
        GeometryReader { proxy in
            let layout = bubbleLayout(in: proxy)
            ZStack {
                if let layout, previewGeneration >= 0, refreshID >= 0 {
                    bubble(layout.step, side: layout.side)
                        .position(layout.point)
                }
            }
            .contentShape(BubbleHitArea(rect: layout?.frame))
        }
    }

    private func bubbleLayout(in proxy: GeometryProxy) -> (step: TutorialStep, side: HintBubbleSide, point: CGPoint, frame: CGRect)? {
        guard let item = visibleItem, let anchor = anchors[item.anchor] else { return nil }
        let rect = proxy[anchor]
        let point = position(for: rect, side: item.side, in: proxy.size)
        return (item.step, item.side, point, frame(around: point, side: item.side))
    }

    private func frame(around point: CGPoint, side: HintBubbleSide) -> CGRect {
        let width: CGFloat = side == .leading ? 220 : 210
        let height: CGFloat = 64
        return CGRect(x: point.x - width / 2, y: point.y - height / 2, width: width, height: height)
    }

    private var visibleItem: HintBubbleItem? {
        let store = TutorialStore()
        return items.first { item in
            store.currentHint(
                in: item.sequence,
                hasCompletedSchoolSetup: appState.profile.hasCompletedOnboarding,
                isAbiturMode: appState.isAbiturMode
            ) == item.step && anchors[item.anchor] != nil
        }
    }

    private func bubble(_ step: TutorialStep, side: HintBubbleSide) -> some View {
        let text = Text(appState.loc(step.bodyKey))
            .font(.caption.weight(.medium))
            .foregroundStyle(Color.white)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(width: 210, alignment: .leading)

        return Group {
            switch side {
            case .below:
                VStack(spacing: -1) {
                    tail(.top)
                    text.background(bubbleFill)
                }
            case .above:
                VStack(spacing: -1) {
                    text.background(bubbleFill)
                    tail(.bottom)
                }
            case .leading:
                HStack(spacing: -1) {
                    text.background(bubbleFill)
                    tail(.trailing)
                }
            }
        }
        .shadow(color: Color.black.opacity(0.35), radius: 8, y: 3)
        .contentShape(Rectangle())
        .onTapGesture {
            TutorialStore().markSeen(step)
            onDismiss?(step)
            refreshID += 1
        }
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(appState.loc("tutorial.gotIt"))
    }

    private var bubbleFill: some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color(red: 0.18, green: 0.18, blue: 0.22))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(AppTheme.accent.opacity(0.7), lineWidth: 1)
            )
    }

    private func tail(_ edge: BubbleTailEdge) -> some View {
        SpeechBubbleTail(edge: edge)
            .fill(Color(red: 0.18, green: 0.18, blue: 0.22))
            .frame(width: edge == .trailing ? 8 : 16, height: edge == .trailing ? 16 : 8)
    }

    private func position(for rect: CGRect, side: HintBubbleSide, in size: CGSize) -> CGPoint {
        let width: CGFloat = 210
        let height: CGFloat = 62
        switch side {
        case .below:
            let x = min(max(rect.midX, width / 2 + 8), size.width - width / 2 - 8)
            return CGPoint(x: x, y: rect.maxY + height / 2 + 4)
        case .above:
            let x = min(max(rect.midX, width / 2 + 8), size.width - width / 2 - 8)
            return CGPoint(x: x, y: rect.minY - height / 2 - 4)
        case .leading:
            let x = max(rect.minX - width / 2 - 4, width / 2 + 8)
            return CGPoint(x: x, y: rect.midY)
        }
    }
}

/// Keeps the rest of the screen tappable while a bubble is visible.
private struct BubbleHitArea: Shape {
    var rect: CGRect?

    func path(in bounds: CGRect) -> Path {
        guard let rect else { return Path() }
        return Path(rect)
    }
}

private enum BubbleTailEdge {
    case top
    case bottom
    case trailing
}

private struct SpeechBubbleTail: Shape {
    var edge: BubbleTailEdge

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch edge {
        case .top:
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        case .bottom:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        case .trailing:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        }
        path.closeSubpath()
        return path
    }
}
