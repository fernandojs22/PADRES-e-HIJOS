#if DEBUG
  import Foundation

  struct FamilyBankCache {
    let accountKey: String
    let familyID: UUID
    let isOwner: Bool
    var directory: URL = .cachesDirectory

    private var file: URL {
      let role = isOwner ? "administrator" : "member"
      return directory.appending(path: "Banks-\(role)-\(familyID.uuidString)-\(accountKey).json")
    }

    func load() -> [FamilyBank]? {
      guard let data = try? Data(contentsOf: file),
        let banks = try? JSONDecoder().decode([FamilyBank].self, from: data)
      else { return nil }
      return banksForOfflineDisplay(banks)
    }

    func save(_ banks: [FamilyBank]) {
      let offlineBanks = banksForOfflineDisplay(banks)
      guard load() != offlineBanks, let data = try? JSONEncoder().encode(offlineBanks)
      else { return }

      try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    func clear() {
      try? FileManager.default.removeItem(at: file)
    }

    func banksForOfflineDisplay(_ banks: [FamilyBank]) -> [FamilyBank] {
      isOwner ? banks : banks.filter { $0.personalOwner == $0.id }
    }
  }
#endif
