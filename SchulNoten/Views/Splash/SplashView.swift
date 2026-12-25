import SwiftUI
import Combine

struct SplashView: View {
    let onComplete: () -> Void

    @State private var animationStart: Date?
    @State private var elapsed: TimeInterval = 0
    @State private var playedHitSounds: Set<Int> = []
    @State private var didFinish = false
    @State private var timerConnected = false

    private let boardSize: CGFloat = 280

    private var splashLogoMaxWidth: CGFloat {
        let base = GradeAimBrandLogo.preferredMaxWidth
        guard ResponsiveLayout.isPad else { return base }
        return base * 0.6
    }

    var body: some View {
        let showEffects = SplashSequence.showEffects(at: elapsed)

        ZStack {
            splashBackground

            VStack(spacing: 28) {
                GradeAimBrandLogo(maxWidth: splashLogoMaxWidth)
                    .opacity(min(1, elapsed / 0.15))

                TargetBoardView(
                    current: nil,
                    target: 15,
                    showHitMark: false,
                    showGoalZone: false,
                    size: boardSize,
                    showFloor: true,
                    highlightedRingIndex: SplashSequence.highlightedRingIndex(at: elapsed),
                    ringHighlightStrength: SplashSequence.ringHighlightStrength(at: elapsed),
                    highlightCenterStrength: SplashSequence.centerHighlightStrength(at: elapsed),
                    fullBoardGlow: SplashSequence.fullBoardGlowStrength(at: elapsed)
                )
                .overlay {
                    if showEffects {
                        ZStack {
                            ForEach(0..<3, id: \.self) { index in
                                if SplashSequence.isDotVisible(at: elapsed, hitIndex: index) {
                                    HitDotView(
                                        diameter: boardSize * 0.042,
                                        pulseScale: SplashSequence.dotPulseScale(at: elapsed, hitIndex: index),
                                        glowStrength: SplashSequence.dotGlowStrength(at: elapsed, hitIndex: index),
                                        dotColor: splashDotColor(for: index)
                                    )
                                    .offset(SplashSequence.hitOffset(size: boardSize, hitIndex: index))
                                }
                            }
                        }
                    }
                }
                .opacity(min(1, elapsed / 0.1))
                .scaleEffect(0.96 + min(1, elapsed / SplashSequence.appearDuration) * 0.04)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onTapGesture { finishIfNeeded() }
        .onReceive(Timer.publish(every: 1 / 60, on: .main, in: .common).autoconnect()) { date in
            guard timerConnected else { return }
            guard let start = animationStart else { return }
            let currentElapsed = date.timeIntervalSince(start)
            elapsed = currentElapsed
            handleElapsed(currentElapsed)
        }
        .onAppear {
            SplashPianoSound.prepare()
            animationStart = Date()
            elapsed = 0
            timerConnected = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                finishIfNeeded()
            }
        }
        .onDisappear {
            timerConnected = false
        }
    }

    private func finishIfNeeded() {
        guard !didFinish else { return }
        didFinish = true
        onComplete()
    }

    private func handleElapsed(_ elapsed: TimeInterval) {
        for index in 0..<3 {
            let impactTime = SplashSequence.hitImpactTime(for: index)
            if elapsed >= impactTime, !playedHitSounds.contains(index) {
                playedHitSounds.insert(index)
                SplashPianoSound.playHit(step: index + 1)
            }
        }

        if SplashSequence.isComplete(at: elapsed), !didFinish {
            finishIfNeeded()
        }
    }

    private func splashDotColor(for hitIndex: Int) -> Color {
        switch hitIndex {
        case 0:
            return .white
        default:
            return AppTheme.goalReachedDotColor
        }
    }

    private var splashBackground: some View {
        ZStack {
            (Color(hex: "#0B0B0D") ?? .black).ignoresSafeArea()
            RadialGradient(
                colors: [Color(hex: "#141418") ?? .gray, Color(hex: "#0B0B0D") ?? .black, .black],
                center: .center,
                startRadius: 40,
                endRadius: 520
            )
            .ignoresSafeArea()
        }
    }
}
