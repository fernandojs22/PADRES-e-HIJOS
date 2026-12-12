#if DEBUG || FAMILY_ICLOUD
  import Foundation

  struct FamilyBankCache {
    struct Contents: Codable, Equatable {
      var banks: [FamilyBank]
      var memberPhotos: [String: Data] = [:]
      var ownerBankID: String? = nil
      var members: [FamilyBankPendingChange.Member]? = nil
      var ledgerGeneration: Int? = nil
    }

    let accountKey: String
    let familyID: UUID
    let isOwner: Bool
    var directory: URL = .cachesDirectory

    private var file: URL {
      let role = isOwner ? "administrator" : "member"
      return directory.appending(path: "Banks-\(role)-\(familyID.uuidString)-\(accountKey).json")
    }

    private var queueFile: URL {
      URL.applicationSupportDirectory.appending(path: "Pending-" + file.lastPathComponent)
    }

    func pendingChanges() throws -> [FamilyBankPendingChange] {
      do {
        let data = try Data(contentsOf: queueFile)
        return try JSONDecoder().decode([FamilyBankPendingChange].self, from: data)
      } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
        return []
      }
    }

    func savePendingChanges(_ changes: [FamilyBankPendingChange]) throws {
      try FileManager.default.createDirectory(
        at: queueFile.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(changes).write(
        to: queueFile, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    func load() -> [FamilyBank]? { contents()?.banks }

    func contents() -> Contents? {
      guard let data = try? Data(contentsOf: file) else { return nil }
      if let saved = try? JSONDecoder().decode(Contents.self, from: data) {
        return scoped(saved)
      }
      guard let banks = try? JSONDecoder().decode([FamilyBank].self, from: data)
      else { return nil }
      return scoped(.init(banks: banks))
    }

    func save(
      _ banks: [FamilyBank], memberPhotos: [String: Data] = [:], ownerBankID: String? = nil,
      members: [FamilyBankPendingChange.Member]? = nil, ledgerGeneration: Int? = nil
    ) {
      let value = scoped(.init(
        banks: banks, memberPhotos: memberPhotos, ownerBankID: ownerBankID, members: members,
        ledgerGeneration: ledgerGeneration))
      guard contents() != value, let data = try? JSONEncoder().encode(value) else { return }
      try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
      try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private func scoped(_ contents: Contents) -> Contents {
      guard isOwner else {
        return .init(
          banks: banksForOfflineDisplay(contents.banks), ledgerGeneration: contents.ledgerGeneration)
      }
      let personalIDs = Set(contents.banks.filter { $0.personalOwner != nil }.map(\.id))
      let photos = contents.memberPhotos.filter { personalIDs.contains($0.key) }
      return .init(
        banks: contents.banks, memberPhotos: photos, ownerBankID: contents.ownerBankID,
        members: contents.members, ledgerGeneration: contents.ledgerGeneration)
    }

    func clear() {
      try? FileManager.default.removeItem(at: file)
    }

    func banksForOfflineDisplay(_ banks: [FamilyBank]) -> [FamilyBank] {
      isOwner ? banks : banks.filter { $0.personalOwner == $0.id }
    }
  }
#endif
