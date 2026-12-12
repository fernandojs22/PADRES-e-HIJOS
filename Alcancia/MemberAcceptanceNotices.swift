#if DEBUG || FAMILY_ICLOUD
  import Foundation

  struct MemberAcceptanceNotices: Codable {
    private var accepted = Set<String>()
    private var unread = Set<String>()
    private var initialized = false

    var count: Int { unread.count }
    var pendingIDs: Set<String> { unread }

    mutating func observe(_ acceptedMembers: Set<String>) {
      if initialized {
        unread.formUnion(acceptedMembers.subtracting(accepted))
        unread.formIntersection(acceptedMembers)
      }
      initialized = true
      accepted = acceptedMembers
    }

    mutating func markScheduled(_ id: String) {
      unread.remove(id)
    }

    static func load(for familyID: UUID) -> Self {
      guard let data = UserDefaults.standard.data(forKey: key(for: familyID)),
        let notices = try? JSONDecoder().decode(Self.self, from: data)
      else { return Self() }
      return notices
    }

    func save(for familyID: UUID) {
      guard let data = try? JSONEncoder().encode(self) else { return }
      UserDefaults.standard.set(data, forKey: Self.key(for: familyID))
    }

    static func remove(for familyID: UUID) {
      UserDefaults.standard.removeObject(forKey: key(for: familyID))
    }

    private static func key(for familyID: UUID) -> String {
      "memberAcceptanceNotices.\(familyID.uuidString)"
    }
  }
#endif
