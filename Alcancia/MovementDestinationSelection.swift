import Foundation

enum MovementDestinationSelection {
  static func initialID(ids: [String], fallback: String) -> String {
    if ids.count == 1 { return ids[0] }
    return ids.isEmpty ? fallback : ""
  }

  static func includesLegacyBank(
    isReady: Bool, hasOnlyOwnerBank: Bool, hasLegacyActivity: Bool
  ) -> Bool {
    isReady && (!hasOnlyOwnerBank || hasLegacyActivity)
  }

  static func isValid(_ selection: String, ids: [String]) -> Bool {
    ids.isEmpty || ids.contains(selection)
  }
}
