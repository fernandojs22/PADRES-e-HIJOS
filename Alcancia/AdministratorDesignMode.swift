import SwiftUI

/// Diseño que ve el administrador en este equipo: infantil o sencillo (el anterior).
/// Solo cambia la presentación; los datos y los permisos son los mismos.
enum AdministratorDesignMode {
  static let simpleKey = "administratorSimpleMode"
}

struct AdministratorSimpleModeToggle: View {
  @AppStorage(AdministratorDesignMode.simpleKey) private var simple = false

  var body: some View {
    Toggle(isOn: $simple) {
      VStack(alignment: .leading, spacing: 2) {
        Text("Modo sencillo").fontWeight(.semibold)
        Text("Apagado se usa el modo infantil.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }
}
