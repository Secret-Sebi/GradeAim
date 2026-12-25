import SwiftUI
import UIKit

private struct LayoutContentWidthKey: EnvironmentKey {
    static let defaultValue: CGFloat = UIScreen.main.bounds.width
}

extension EnvironmentValues {
    var layoutContentWidth: CGFloat {
        get { self[LayoutContentWidthKey.self] }
        set { self[LayoutContentWidthKey.self] = newValue }
    }
}

enum ResponsiveLayout {
    static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    static func contentWidth(for size: CGSize) -> CGFloat {
        size.width
    }
}

struct ResponsiveAppContainer<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                AppTheme.screenBackground.ignoresSafeArea()

                content()
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .top)
                    .environment(\.layoutContentWidth, proxy.size.width)
            }
        }
    }
}
