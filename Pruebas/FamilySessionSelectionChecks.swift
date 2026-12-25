import Foundation

#if XCODE_TESTS
  @testable import Alcancia
#else
  @main
  @MainActor
  struct FamilySessionSelectionChecksEntry {
    static func main() throws { try FamilySessionSelectionChecks.main() }
  }
#endif
struct FamilySessionSelectionChecks {
  static func main() throws {
    let family = UUID()
    let account = "cuenta-confirmada"
    let administrator = FamilySessionSelection(
      familyID: family, isOwner: true, accountKey: account)
    let resumed = try require(FamilySessionSelection(storedValue: administrator.storedValue))
    precondition(resumed == administrator)
    precondition(resumed.accepts(accountKey: account))
    precondition(!resumed.accepts(accountKey: "otra-cuenta"))
    precondition(resumed.matches(familyID: family, isOwner: true))
    precondition(!resumed.matches(familyID: family, isOwner: false))
    precondition(!resumed.matches(familyID: UUID(), isOwner: true))

    let previous = try require(FamilySessionSelection(storedValue: "member:\(family.uuidString)"))
    precondition(previous.accountKey == nil && previous.accepts(accountKey: account))
    precondition(previous.matches(familyID: family, isOwner: false))
    precondition(FamilySessionSelection(storedValue: "") == nil)
    precondition(FamilySessionSelection(storedValue: "member:\(family.uuidString):") == nil)
    precondition(resumed.canRestoreLocally(
      currentAccountKey: nil, checkedAccountKey: nil, deviceIdentityMatches: true))
    precondition(resumed.canRestoreLocally(
      currentAccountKey: nil, checkedAccountKey: account, deviceIdentityMatches: nil))
    precondition(!resumed.canRestoreLocally(
      currentAccountKey: nil, checkedAccountKey: nil, deviceIdentityMatches: nil))
    precondition(!resumed.canRestoreLocally(
      currentAccountKey: "otra-cuenta", checkedAccountKey: account, deviceIdentityMatches: true))
    precondition(!resumed.canRestoreLocally(
      currentAccountKey: account, checkedAccountKey: account, deviceIdentityMatches: false))
    precondition(!previous.canRestoreLocally(
      currentAccountKey: account, checkedAccountKey: account, deviceIdentityMatches: true))
    print("Selección recordada, cuenta, familia, rol y formato anterior verificados.")
  }

  private static func require(_ selection: FamilySessionSelection?) throws
    -> FamilySessionSelection
  {
    guard let selection else { throw CocoaError(.coderReadCorrupt) }
    return selection
  }
}
