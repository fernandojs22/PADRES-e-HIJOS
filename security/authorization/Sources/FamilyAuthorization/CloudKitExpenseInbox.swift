#if canImport(CloudKit)
  import CloudKit
  import CoreFoundation
  import Foundation

  @available(iOS 17, macOS 14, *)
  public enum CloudKitExpenseInbox {
    public enum Failure: Error {
      case unexpectedInbox
      case unverifiedAuthor
      case invalidRequest
    }

    /// Fetch only from the administrator's private database. Resolve the inbox zone and expected
    /// author from the administrator's verified family and participant records.
    public static func fetchRequest(
      _ recordID: CKRecord.ID,
      in container: CKContainer,
      inboxZoneID: CKRecordZone.ID,
      expectedAuthor: CKRecord.ID
    ) async throws -> ExpenseIntake.Request {
      guard recordID.zoneID == inboxZoneID else { throw Failure.unexpectedInbox }
      let record = try await container.privateCloudDatabase.record(for: recordID)
      guard record.creatorUserRecordID == expectedAuthor,
        record.lastModifiedUserRecordID == expectedAuthor
      else { throw Failure.unverifiedAuthor }
      guard record.recordType == "ExpenseRequest",
        let requestID = UUID(uuidString: recordID.recordName),
        let bankID = (record["piggyBankID"] as? String).flatMap(UUID.init(uuidString:)),
        let amount = record["amountInMinorUnits"] as? NSNumber,
        CFGetTypeID(amount) != CFBooleanGetTypeID(),
        ["c", "s", "i", "l", "q"].contains(String(cString: amount.objCType)),
        let minorUnits = Int(exactly: amount.int64Value)
      else { throw Failure.invalidRequest }
      return ExpenseIntake.Request(id: requestID, bankID: bankID, amountInMinorUnits: minorUnits)
    }
  }
#endif
