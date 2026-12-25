import SwiftUI

extension View {
    func editShake(isActive: Bool) -> some View {
        modifier(WiggleModifier(isActive: isActive))
    }
}

private struct WiggleModifier: ViewModifier {
    let isActive: Bool

    func body(content: Content) -> some View {
        Group {
            if isActive {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: false)) { context in
                    let angle = sin(context.date.timeIntervalSinceReferenceDate * 35) * 1.0
                    content.rotationEffect(.degrees(angle))
                }
            } else {
                content
                    .rotationEffect(.degrees(0))
                    .transaction { transaction in
                        transaction.animation = nil
                    }
            }
        }
        .animation(nil, value: isActive)
    }
}
