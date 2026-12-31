import SwiftUI
import UIKit

enum DreamLeading {
  case none
  case back
  case close
}

/// Estructura común: encabezado grande, contenido deslizable y fondo crema.
struct DreamScreen<Trailing: View, Content: View>: View {
  typealias Leading = DreamLeading

  @Environment(\.dismiss) private var dismiss
  @Environment(\.dreamLayout) private var layout
  let title: Text?
  let subtitle: Text?
  let leading: Leading
  /// Falso mientras una operación no permite salir de la pantalla.
  let backEnabled: Bool
  let trailing: Trailing
  let content: Content

  init(
    title: Text?, subtitle: Text? = nil, leading: Leading = .none, backEnabled: Bool = true,
    @ViewBuilder trailing: () -> Trailing, @ViewBuilder content: () -> Content
  ) {
    self.backEnabled = backEnabled
    self.title = title
    self.subtitle = subtitle
    self.leading = leading
    self.trailing = trailing()
    self.content = content()
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: layout.isTablet ? 20 : 14) {
        header
        content
      }
      .frame(maxWidth: 1_120, alignment: .leading)
      .frame(maxWidth: .infinity)
      .padding(.horizontal, layout.isTablet ? 28 : 18)
      .padding(.top, layout.isTablet ? 20 : 6)
      .padding(.bottom, 24)
    }
    .scrollDismissesKeyboard(.interactively)
    // Mantiene legible la hora cuando el contenido pasa por detrás.
    .safeAreaInset(edge: .top, spacing: 0) {
      Color.clear.frame(height: 0)
        .background(Palette.background.opacity(0.94), ignoresSafeAreaEdges: .top)
    }
    .background(Palette.background.ignoresSafeArea())
    .background { if leading == .back { SwipeBackEnabler(enabled: backEnabled) } }
    .foregroundStyle(Palette.ink)
    .tint(Palette.blue)
    .toolbar(.hidden, for: .navigationBar)
  }

  @ViewBuilder
  private var header: some View {
    if title != nil || leading != .none {
      HStack(alignment: .center, spacing: 12) {
        if leading != .none {
          Button { dismiss() } label: {
            Image(systemName: leading == .back ? "chevron.left" : "xmark")
              .font(.system(size: 17, weight: .heavy))
              .frame(width: 44, height: 44)
              .background {
                Circle().fill(Palette.surface)
                  .shadow(color: Palette.shadow.opacity(0.1), radius: 6, y: 4)
              }
          }
          .buttonStyle(DreamPressStyle())
          .disabled(!backEnabled)
          .opacity(backEnabled ? 1 : 0)
          .accessibilityLabel(leading == .back ? "Volver" : "Cerrar")
        }
        VStack(alignment: .leading, spacing: 3) {
          title?
            .dreamFont(
              layout.isTablet ? 36 : (leading == .none ? 30 : 26), .heavy, relativeTo: .largeTitle)
            .minimumScaleFactor(0.7)
            .accessibilityAddTraits(.isHeader)
          subtitle?
            .dreamFont(layout.isTablet ? 17 : 15, .medium, relativeTo: .subheadline)
            .foregroundStyle(Palette.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        trailing
      }
    }
  }
}

extension DreamScreen where Trailing == EmptyView {
  init(
    title: Text?, subtitle: Text? = nil, leading: Leading = .none, backEnabled: Bool = true,
    @ViewBuilder content: () -> Content
  ) {
    self.init(
      title: title, subtitle: subtitle, leading: leading, backEnabled: backEnabled,
      trailing: { EmptyView() },
      content: content)
  }
}

/// Conserva el gesto de volver desde el borde aunque la barra del sistema esté oculta.
private struct SwipeBackEnabler: UIViewControllerRepresentable {
  let enabled: Bool

  func makeUIViewController(context: Context) -> Controller { Controller() }
  func updateUIViewController(_ controller: Controller, context: Context) {
    controller.enabled = enabled
  }

  final class Controller: UIViewController, UIGestureRecognizerDelegate {
    var enabled = true
    private weak var previousDelegate: UIGestureRecognizerDelegate?

    override func viewDidAppear(_ animated: Bool) {
      super.viewDidAppear(animated)
      guard let gesture = navigationController?.interactivePopGestureRecognizer else { return }
      if !(gesture.delegate is Controller) { previousDelegate = gesture.delegate }
      gesture.delegate = self
      gesture.isEnabled = true
    }

    override func viewWillDisappear(_ animated: Bool) {
      super.viewWillDisappear(animated)
      if let gesture = navigationController?.interactivePopGestureRecognizer,
        gesture.delegate === self, let previousDelegate
      {
        gesture.delegate = previousDelegate
      }
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
      enabled && (navigationController?.viewControllers.count ?? 0) > 1
    }
  }
}
