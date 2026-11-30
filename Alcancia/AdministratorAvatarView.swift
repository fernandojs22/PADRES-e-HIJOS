import SwiftUI

struct AdministratorAvatarView: View {
  var body: some View {
    Image("Avatar")
      .resizable()
      .scaledToFit()
      .frame(width: 56, height: 56)
      .background(Color.indigo.opacity(0.1), in: Circle())
      .clipShape(Circle())
      .accessibilityLabel("Avatar del administrador Fernando")
  }
}
