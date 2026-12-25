import Foundation

#if XCODE_TESTS
  @testable import Alcancia
#else
  @main
  @MainActor
  struct FamilyBankProfileChecksEntry {
    static func main() throws { try FamilyBankProfileChecks.main() }
  }
#endif
struct FamilyBankProfileChecks {
  static func main() throws {
    let directory = URL.temporaryDirectory.appending(path: "cofre-profile-\(UUID())")
    defer { try? FileManager.default.removeItem(at: directory) }
    var personal = FamilyBank(
      id: "member", name: "Xavier de los Santos García", currency: "DOP",
      personalOwner: "member", movements: [.init(id: UUID(), amount: 15_000, concept: "Mesada")])
    let shared = FamilyBank(
      id: "shared", name: "Viaje", currency: "DOP", personalOwner: nil, movements: [])

    let request = UUID()
    let accepted = try personal.rename(to: " Xavier ", memberRequestID: request)
    precondition(accepted && personal.displayName == "Xavier")
    precondition(personal.name == "Xavier de los Santos García")
    precondition(personal.balance == 15_000 && personal.movements.count == 1)
    _ = try personal.rename(to: "Mis ahorros")
    let repeated = try personal.rename(to: "Xavier", memberRequestID: request)
    precondition(!repeated && personal.displayName == "Mis ahorros")
    precondition(FamilyBank.validatedName("  ") == nil)
    precondition(FamilyBank.validatedName("Dos\nlíneas") == nil)
    precondition(FamilyBank.validatedName(String(repeating: "a", count: 41)) == nil)

    let family = UUID()
    let administrator = FamilyBankCache(
      accountKey: "admin", familyID: family, isOwner: true, directory: directory)
    let member = FamilyBankCache(
      accountKey: "member", familyID: family, isOwner: false, directory: directory)
    let other = FamilyBankCache(
      accountKey: "other", familyID: family, isOwner: false, directory: directory)
    let secondFamily = FamilyBankCache(
      accountKey: "member", familyID: UUID(), isOwner: false, directory: directory)

    let samplePhoto = Data([1, 2, 3])
    let photos = [personal.id: samplePhoto, shared.id: samplePhoto]
    administrator.save([personal, shared], memberPhotos: photos, ownerBankID: "owner")
    member.save([personal, shared], memberPhotos: photos, ownerBankID: "owner")
    precondition(administrator.load() == [personal, shared])
    precondition(administrator.contents()?.memberPhotos == [personal.id: samplePhoto])
    precondition(administrator.contents()?.ownerBankID == "owner")
    precondition(member.load() == [personal])
    precondition(member.contents()?.memberPhotos.isEmpty == true)
    precondition(member.contents()?.ownerBankID == nil)
    precondition(other.load() == nil && secondFamily.load() == nil)
    member.clear()
    precondition(member.load() == nil && administrator.load() == [personal, shared])
    print("Nombre de alcancía, reintentos y copia local aislada verificados.")
  }
}
