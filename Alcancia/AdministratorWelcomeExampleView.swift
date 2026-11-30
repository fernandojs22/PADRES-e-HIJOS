import SwiftUI

struct AdministratorWelcomeExampleView: View {
  @State private var displayName = ""

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            Text("¡Empecemos!").font(.headline)
            Text("Prepara tu perfil para administrar alcancías familiares.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "person.crop.circle.badge.checkmark")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(Color.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }
      Section {
        TextField("Nombre visible", text: $displayName)
          .textInputAutocapitalization(.words)
      } header: {
        Text("Tu perfil")
      } footer: {
        Text("Este nombre ayudará a los integrantes a reconocerte.")
      }
      Section("Después podrás") {
        Label("Crear alcancías", systemImage: "plus.circle")
        Label("Invitar a integrantes", systemImage: "person.badge.plus")
      }
      Section {
        NavigationLink {
          WelcomeSuccessExampleView(kind: .administrator)
        } label: {
          Label("Continuar", systemImage: "arrow.right.circle.fill")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .disabled(displayName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Text("Ejemplo: aún no se crea un perfil ni se vincula una cuenta.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Comenzar")
    .navigationBarTitleDisplayMode(.inline)
  }
}
