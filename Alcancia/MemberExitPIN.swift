#if DEBUG || FAMILY_ICLOUD
  import CommonCrypto
  import Foundation
  import Security

  struct MemberExitPIN {
    private static let saltSize = 16
    private static let keySize = 32
    private static let rounds: UInt32 = 210_000

    let salt: Data
    let verifier: Data

    enum Failure: Error {
      case invalidPIN
      case invalidRecord
      case derivationFailed
    }

    static func isValid(_ pin: String) -> Bool {
      pin.utf8.count == 4 && pin.utf8.allSatisfy { (48...57).contains($0) }
    }

    init(pin: String) throws {
      var bytes = [UInt8](repeating: 0, count: Self.saltSize)
      guard SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) == errSecSuccess else {
        throw Failure.derivationFailed
      }
      let salt = Data(bytes)
      self.salt = salt
      verifier = try Self.derive(pin, salt: salt)
    }

    init(salt: Data, verifier: Data) throws {
      guard salt.count == Self.saltSize, verifier.count == Self.keySize else {
        throw Failure.invalidRecord
      }
      self.salt = salt
      self.verifier = verifier
    }

    func matches(_ pin: String) throws -> Bool {
      let candidate = try Self.derive(pin, salt: salt)
      let difference = zip(candidate, verifier).reduce(UInt8(0)) { $0 | ($1.0 ^ $1.1) }
      return difference == 0
    }

    private static func derive(_ pin: String, salt: Data) throws -> Data {
      guard isValid(pin) else { throw Failure.invalidPIN }
      let saltBytes = [UInt8](salt)
      var key = [UInt8](repeating: 0, count: keySize)
      let status = CCKeyDerivationPBKDF(
        CCPBKDFAlgorithm(kCCPBKDF2), pin, pin.utf8.count, saltBytes, saltBytes.count,
        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds, &key, keySize)
      guard status == kCCSuccess else { throw Failure.derivationFailed }
      return Data(key)
    }
  }

  struct MemberExitPINAttempts {
    let key: String
    var defaults: UserDefaults = .standard

    func isBlocked(at now: Date = .now) -> Bool {
      defaults.double(forKey: key + ".until") > now.timeIntervalSince1970
    }

    func recordFailure(at now: Date = .now) {
      let count = defaults.integer(forKey: key) + 1
      if count >= 5 {
        defaults.set(now.addingTimeInterval(60).timeIntervalSince1970, forKey: key + ".until")
        defaults.removeObject(forKey: key)
      } else {
        defaults.set(count, forKey: key)
      }
    }

    func clear() {
      defaults.removeObject(forKey: key)
      defaults.removeObject(forKey: key + ".until")
    }
  }
#endif
