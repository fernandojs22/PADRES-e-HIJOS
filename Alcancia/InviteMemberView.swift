import SwiftUI

struct InviteMemberView: View {
  var onFinish: () -> Void = {}
  @State private var memberName = ""
  @State private var showingExample = false

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Ahorremos en familia!").font(.headline)
            Text("Invita a alguien a tener su propia alcancía.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "person.2.fill")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section {
        TextField("Nombre o apodo", text: $memberName)
          .textInputAutocapitalization(.words)
      } header: {
        Text("¿A quién quieres invitar?")
      } footer: {
        Text("Usa un nombre que te ayude a identificar a la persona.")
      }

      Section("¿Cómo funcionará?") {
        Label("Prepara una invitación para compartir.", systemImage: "1.circle.fill")
        Label("La persona la abre y acepta en su iPhone.", systemImage: "2.circle.fill")
        Label("Después podrá consultar su alcancía.", systemImage: "3.circle.fill")
      }

      Section {
        Button {
          showingExample = true
        } label: {
          Label("Enviar invitación", systemImage: "envelope.badge.fill")
            .frame(maxWidth: .infinity)
        }
        .disabled(memberName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Text("Demostración: no se enviará ninguna invitación.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Invitar a una persona")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Ejemplo de invitación", isPresented: $showingExample) {
      Button("Entendido") { onFinish() }
    } message: {
      Text(verbatim: AppLanguage.format(
        "Invitación para %@.\n\nEsto es una demostración: no se envió ninguna invitación ni se vinculó ningún dispositivo.",
        memberName.trimmingCharacters(in: .whitespacesAndNewlines)))
    }
  }
}

struct InviteMemberView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { InviteMemberView() }
  }
}
