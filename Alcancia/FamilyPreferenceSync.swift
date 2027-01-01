#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import Foundation
  import Observation

  @MainActor
  @Observable
  final class FamilyPreferenceSync {
    static let shared = FamilyPreferenceSync()

    private struct Edit<Value: Codable & Equatable>: Codable, Equatable {
      let value: Value
      let date: Date
      let id: String

      static func changed(_ value: Value, after previous: Self?) -> Self {
        let next = previous.map { $0.date.addingTimeInterval(0.001) } ?? .distantPast
        return .init(value: value, date: max(.now, next), id: UUID().uuidString)
      }

      static func legacy(_ value: Value) -> Self {
        .init(value: value, date: .distantPast, id: "")
      }

      func merged(with other: Self?) -> Self {
        guard let other else { return self }
        if date != other.date { return date > other.date ? self : other }
        return id > other.id ? self : other
      }
    }

    private struct Preferences: Codable, Equatable {
      var gender: Edit<FamilyOnboardingProfile.Gender>?
      var year: Edit<Int>?
      var concepts: Edit<[String]>?

      func merged(with other: Self) -> Self {
        .init(
          gender: gender?.merged(with: other.gender) ?? other.gender,
          year: year?.merged(with: other.year) ?? other.year,
          concepts: concepts?.merged(with: other.concepts) ?? other.concepts)
      }
    }

    private struct Portrait: Codable, Equatable {
      var data: Data
      var animal: String
    }

    // Las versiones anteriores no escriben este registro y no pueden borrar estos campos.
    private struct OwnerIdentity: Codable, Equatable {
      var greeting: Edit<String>?
      var portrait: Edit<Portrait>?

      func merged(with other: Self) -> Self {
        .init(greeting: greeting?.merged(with: other.greeting) ?? other.greeting,
              portrait: portrait?.merged(with: other.portrait) ?? other.portrait)
      }
    }

    private var changes: [String: Int] = [:]
    @ObservationIgnored private var syncing: Set<String> = []

    private static let recordType = "FamilyPrivatePreferences"

    static func conceptsKey(account: String, familyID: UUID) -> String {
      "depositConcepts.\(account).\(familyID.uuidString)"
    }

    private static var calendar: Calendar {
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = TimeZone(secondsFromGMT: 0)!
      return calendar
    }

    func profile(at key: String, local: FamilyOnboardingProfile?) -> FamilyOnboardingProfile? {
      // La lectura de la revisión actualiza los perfiles que SwiftUI mantiene abiertos.
      _ = changes[key]
      guard let saved = try? read(key), saved.gender != nil || saved.year != nil else { return local }
      var profile = local ?? .init(nickname: "", gender: .unspecified, birthDate: nil, avatar: "")
      if let gender = saved.gender { profile.gender = gender.value }
      if let year = saved.year?.value,
        profile.birthDate.map({ Self.calendar.component(.year, from: $0) }) != year
      {
        profile.birthDate = Self.calendar.date(
          from: DateComponents(year: year, month: 1, day: 1, hour: 12))
      }
      return profile
    }

    func saveProfile(
      at key: String, gender: FamilyOnboardingProfile.Gender?, birthDate: Date?
    ) throws {
      var saved = try read(key)
      if let gender, saved.gender?.value != gender {
        saved.gender = .changed(gender, after: saved.gender)
      }
      if let birthDate {
        let year = Self.calendar.component(.year, from: birthDate)
        if saved.year?.value != year { saved.year = .changed(year, after: saved.year) }
      }
      try write(saved, at: key)
    }

    func concepts(profileKey: String?, storageKey: String?) -> [String] {
      if let profileKey {
        _ = changes[profileKey]
        if let concepts = try? read(profileKey).concepts?.value { return concepts }
      }
      return DepositConcepts.custom(
        from: storageKey.flatMap { UserDefaults.standard.data(forKey: $0) })
    }

    func saveConcepts(_ concepts: [String], profileKey: String) throws {
      var saved = try read(profileKey)
      saved.concepts = .changed(concepts, after: saved.concepts)
      try write(saved, at: profileKey)
    }

    func saveGreeting(_ name: String, at key: String) throws {
      var saved = try readIdentity(key)
      if saved.greeting?.value != name { saved.greeting = .changed(name, after: saved.greeting) }
      try writeIdentity(saved, at: key)
    }

    func savePortrait(_ data: Data, animal: String, at key: String) throws {
      var saved = try readIdentity(key)
      let portrait = Portrait(data: data, animal: animal)
      if saved.portrait?.value != portrait { saved.portrait = .changed(portrait, after: saved.portrait) }
      try writeIdentity(saved, at: key)
    }

    /// Lee y escribe únicamente en la base privada de la cuenta confirmada.
    func synchronize(
      store: FamilySharingStore, family: FamilySharingStore.Membership, account: String,
      isSelected: () -> Bool
    ) async {
      let key = FamilyOnboardingProfile.photoKey(account: account, family: family)
      guard isSelected(), syncing.insert(key).inserted else { return }
      defer { syncing.remove(key) }

      let container = store.container
      let database = container.privateCloudDatabase
      let id = CKRecord.ID(recordName: "FamilyPreferences-\(family.familyID)-\(family.isOwner)")
      let conceptsKey = family.isOwner ? Self.conceptsKey(account: account, familyID: family.familyID) : nil
      do {
        let user = try await container.userRecordID()
        guard FamilySharingStore.ledgerKey(for: user) == account, isSelected() else { return }

        let record: CKRecord
        do {
          record = try await database.record(for: id)
        } catch let error as CKError where error.code == .unknownItem {
          record = CKRecord(recordType: Self.recordType, recordID: id)
        }
        guard isSelected() else { return }
        let remote = try (record["preferences"] as? Data).map {
          try JSONDecoder().decode(Preferences.self, from: $0)
        } ?? Preferences()

        var merged = try read(key).merged(with: remote)
        // Solo migra valores antiguos cuando no existen en iCloud ni en la cola local.
        if let legacy = FamilyOnboardingProfile.loadLocal(at: key) {
          if merged.gender == nil { merged.gender = .legacy(legacy.gender) }
          if merged.year == nil, let date = legacy.birthDate {
            merged.year = .legacy(Self.calendar.component(.year, from: date))
          }
        }
        if let conceptsKey, merged.concepts == nil,
          let data = UserDefaults.standard.data(forKey: conceptsKey),
          let concepts = try? JSONDecoder().decode([String].self, from: data)
        {
          merged.concepts = .legacy(concepts)
        }
        try write(merged, at: key)
        if merged != remote {
          record["preferences"] = try JSONEncoder().encode(merged)
          let result = try await database.modifyRecords(
            saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
          _ = try result.saveResults[id]?.get()
        }
        guard family.isOwner, isSelected() else { return }
        try await synchronizeOwnerIdentity(database: database, familyID: family.familyID,
          account: account, key: key, isSelected: isSelected)
      } catch {
        // Los valores quedan persistidos para el próximo intento, incluso ante conflictos.
      }
    }

    private func synchronizeOwnerIdentity(
      database: CKDatabase, familyID: UUID, account: String, key: String, isSelected: () -> Bool
    ) async throws {
      let id = CKRecord.ID(recordName: "FamilyOwnerIdentity-\(familyID)")
      let record: CKRecord
      do { record = try await database.record(for: id) }
      catch let error as CKError where error.code == .unknownItem {
        record = CKRecord(recordType: Self.recordType, recordID: id)
      }
      guard isSelected() else { return }
      let remote = try (record["preferences"] as? Data).map {
        try JSONDecoder().decode(OwnerIdentity.self, from: $0)
      } ?? OwnerIdentity()
      var merged = try readIdentity(key).merged(with: remote)
      let defaults = UserDefaults.standard
      let greetingKey = key + ".greeting"
      let legacyName = FamilyOnboardingProfile.loadLocal(at: key).flatMap { _ in
        defaults.string(forKey: "administrator.greeting.\(account)")
      }
      if merged.greeting == nil, let name = defaults.string(forKey: greetingKey) ?? legacyName, !name.isEmpty {
        merged.greeting = .legacy(name)
      }
      if merged.portrait == nil, let data = defaults.data(forKey: key) {
        merged.portrait = .legacy(.init(data: data, animal: defaults.string(forKey: FamilyOnboardingProfile.animalKey(for: key)) ?? ""))
      }
      try writeIdentity(merged, at: key)
      if let greeting = merged.greeting?.value, defaults.string(forKey: greetingKey) != greeting {
        defaults.set(greeting, forKey: greetingKey)
      }
      if let portrait = merged.portrait?.value, defaults.data(forKey: key) != portrait.data {
        defaults.set(portrait.data, forKey: key)
        defaults.set(portrait.animal, forKey: FamilyOnboardingProfile.animalKey(for: key))
      }
      guard merged != remote, isSelected() else { return }
      record["preferences"] = try JSONEncoder().encode(merged)
      let result = try await database.modifyRecords(
        saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
      _ = try result.saveResults[id]?.get()
    }

    private func readIdentity(_ key: String) throws -> OwnerIdentity {
      do { return try JSONDecoder().decode(OwnerIdentity.self, from: Data(contentsOf: file(for: key + ".identity"))) }
      catch let error as CocoaError where error.code == .fileReadNoSuchFile { return OwnerIdentity() }
    }

    private func writeIdentity(_ values: OwnerIdentity, at key: String) throws {
      guard try readIdentity(key) != values else { return }
      let url = file(for: key + ".identity")
      try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(values).write(to: url, options: [.atomic, .completeFileProtection])
      changes[key, default: 0] += 1
    }

    private func read(_ key: String) throws -> Preferences {
      let url = file(for: key)
      do {
        return try JSONDecoder().decode(Preferences.self, from: Data(contentsOf: url))
      } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
        return Preferences()
      }
    }

    private func write(_ values: Preferences, at key: String) throws {
      guard try read(key) != values else { return }
      let url = file(for: key)
      try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(values).write(to: url, options: [.atomic, .completeFileProtection])
      changes[key, default: 0] += 1
    }

    private func file(for key: String) -> URL {
      URL.applicationSupportDirectory.appending(path: "Preferences-\(key).json")
    }
  }
#endif
