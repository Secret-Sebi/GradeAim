import AuthenticationServices
import SwiftUI

/// Apple Human Interface Guidelines–compliant Sign in with Apple control.
struct SignInWithAppleButtonView: UIViewRepresentable {
  let mode: AuthPresentationMode
  let isEnabled: Bool
  let onRequest: () -> Void

  enum AuthPresentationMode {
    case signIn
    case signUp

    var buttonType: ASAuthorizationAppleIDButton.ButtonType {
      switch self {
      case .signIn: return .signIn
      case .signUp: return .signUp
      }
    }
  }

  func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
    let button = ASAuthorizationAppleIDButton(type: mode.buttonType, style: .white)
    button.cornerRadius = 10
    button.addTarget(context.coordinator, action: #selector(Coordinator.didTap), for: .touchUpInside)
    return button
  }

  func updateUIView(_ uiView: ASAuthorizationAppleIDButton, context: Context) {
    uiView.isEnabled = isEnabled
    uiView.alpha = isEnabled ? 1 : 0.45
  }

  func makeCoordinator() -> Coordinator {
    Coordinator(onRequest: onRequest)
  }

  final class Coordinator: NSObject {
    let onRequest: () -> Void

    init(onRequest: @escaping () -> Void) {
      self.onRequest = onRequest
    }

    @objc func didTap() {
      onRequest()
    }
  }
}