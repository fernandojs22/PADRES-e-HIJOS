import Foundation

#if XCODE_TESTS
  @testable import Alcancia
#else
  @main
  @MainActor
  struct MemberExitPINChecksEntry {
    static func main() throws { try MemberExitPINChecks.main() }
  }
#endif
struct MemberExitPINChecks {
  static func main() throws {
    precondition(MemberExitPIN.isValid("0123"))
    for invalid in ["", "123", "12345", "１２３４", "12a4"] {
      precondition(!MemberExitPIN.isValid(invalid))
    }

    let first = try MemberExitPIN(pin: "0123")
    let second = try MemberExitPIN(pin: "0123")
    precondition(first.salt != second.salt)
    precondition(first.verifier != second.verifier)
    let stored = try MemberExitPIN(salt: first.salt, verifier: first.verifier)
    let matches = try stored.matches("0123")
    let rejects = try !stored.matches("1234")
    precondition(matches && rejects)
    do {
      _ = try MemberExitPIN(salt: Data(), verifier: first.verifier)
      preconditionFailure("Accepted a malformed CloudKit record")
    } catch MemberExitPIN.Failure.invalidRecord {}

    let suite = "MemberExitPINChecks.\(UUID())"
    guard let defaults = UserDefaults(suiteName: suite) else {
      preconditionFailure("Could not prepare isolated preferences")
    }
    defer { defaults.removePersistentDomain(forName: suite) }
    let attempts = MemberExitPINAttempts(key: "member-family", defaults: defaults)
    let otherFamily = MemberExitPINAttempts(key: "other-family", defaults: defaults)
    let now = Date(timeIntervalSince1970: 100)
    for _ in 0..<4 { attempts.recordFailure(at: now) }
    precondition(!attempts.isBlocked(at: now))
    attempts.recordFailure(at: now)
    let reopened = MemberExitPINAttempts(key: attempts.key, defaults: defaults)
    precondition(reopened.isBlocked(at: now.addingTimeInterval(59)))
    precondition(!otherFamily.isBlocked(at: now))
    precondition(!reopened.isBlocked(at: now.addingTimeInterval(60)))
    attempts.clear()
    precondition(!reopened.isBlocked(at: now))
    print("Member exit PIN checks passed")
  }
}
