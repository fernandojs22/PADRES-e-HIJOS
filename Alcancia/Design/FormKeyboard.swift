import SwiftUI
import UIKit

enum FormKeyboard {
  static func dismiss() {
    UIApplication.shared.sendAction(
      #selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
  }
}

extension View {
  /// Espera a que la vista pueda recibir foco y lo solicita una sola vez.
  func initialFormFocus(
    when ready: Bool = true, _ focus: @escaping () -> Void
  ) -> some View {
    modifier(InitialFormFocus(ready: ready, focus: focus))
  }

  func formKeyboard(
    _ type: UIKeyboardType = .default, capitalization: TextInputAutocapitalization = .sentences,
    initialFocus: Bool = false
  ) -> some View {
    modifier(FormFieldKeyboard(type: type, capitalization: capitalization, initialFocus: initialFocus))
  }

  func formKeyboardDone(when focused: Bool, action: @escaping () -> Void) -> some View {
    toolbar {
      if focused {
        ToolbarItemGroup(placement: .keyboard) {
          Spacer()
          Button("Listo", action: action)
        }
      }
    }
  }
}

private struct InitialFormFocus: ViewModifier {
  @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
  @State private var requested = false
  let ready: Bool
  let focus: () -> Void

  func body(content: Content) -> some View {
    content.task(id: ready && !voiceOver) {
      guard ready, !voiceOver, !requested else { return }
      // Deja que termine la transición de navegación o de la hoja.
      do {
        try await Task.sleep(for: .milliseconds(280))
      } catch {
        return
      }
      requested = true
      focus()
    }
  }
}

private struct FormFieldKeyboard: ViewModifier {
  @FocusState private var focused: Bool
  let type: UIKeyboardType
  let capitalization: TextInputAutocapitalization
  let initialFocus: Bool

  func body(content: Content) -> some View {
    content
      .keyboardType(type)
      .textInputAutocapitalization(capitalization)
      .focused($focused)
      .submitLabel(.done)
      .onSubmit { if focused { focused = false } }
      .initialFormFocus(when: initialFocus) { focused = true }
      .formKeyboardDone(when: focused && (type == .numberPad || type == .decimalPad)) {
        focused = false
      }
  }
}
