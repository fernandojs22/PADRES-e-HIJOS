#if DEBUG || FAMILY_ICLOUD
  import Foundation

  struct FamilySessionSelection: Equatable {
    let familyID: UUID
    let isOwner: Bool
    let accountKey: String?

    init(familyID: UUID, isOwner: Bool, accountKey: String) {
      self.familyID = familyID
      self.isOwner = isOwner
      self.accountKey = accountKey
    }

    init?(storedValue: String) {
      let parts = storedValue.split(separator: ":", omittingEmptySubsequences: false)
      guard (2...3).contains(parts.count), let id = UUID(uuidString: String(parts[1])),
        parts[0] == "administrator" || parts[0] == "member"
      else { return nil }
      if parts.count == 3 {
        guard !parts[2].isEmpty else { return nil }
        accountKey = String(parts[2])
      } else {
        accountKey = nil
      }
      familyID = id
      isOwner = parts[0] == "administrator"
    }

    var storedValue: String {
      let role = isOwner ? "administrator" : "member"
      return [role, familyID.uuidString, accountKey].compactMap { $0 }.joined(separator: ":")
    }

    func matches(familyID: UUID, isOwner: Bool) -> Bool {
      self.familyID == familyID && self.isOwner == isOwner
    }

    func canRestoreLocally(
      currentAccountKey: String?, checkedAccountKey: String?, deviceIdentityMatches: Bool?
    ) -> Bool {
      guard let accountKey, currentAccountKey == nil || currentAccountKey == accountKey
      else { return false }
      return deviceIdentityMatches ?? (checkedAccountKey == accountKey)
    }

    func accepts(accountKey: String) -> Bool {
      self.accountKey == nil || self.accountKey == accountKey
    }
  }
#endif
