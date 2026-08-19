import SwiftUI

extension View {
    func editShake(isActive: Bool) -> some View {
        modifier(WiggleModifier(isActive: isActive))
    }
}

private struct WiggleModifier: ViewModifier {
    let isActive: Bool
    @State private var wiggle = false

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(isActive ? (wiggle ? 1.0 : -1.0) : 0))
            .onAppear { startIfNeeded() }
            .onChange(of: isActive) { _, active in
                if active { startWiggle() } else { wiggle = false }
            }
    }

    private func startIfNeeded() {
        if isActive { startWiggle() }
    }

    private func startWiggle() {
        withAnimation(.easeInOut(duration: 0.18).repeatForever(autoreverses: true)) {
            wiggle.toggle()
        }
    }
}
