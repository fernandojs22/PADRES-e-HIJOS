import Foundation

enum AppLanguage {
  static let preferenceKey = "appLanguage"
  static let system = "system"

  static func locale(for preference: String) -> Locale {
    switch preference {
    case "es": return Locale(identifier: "es_DO")
    case "en": return Locale(identifier: "en_US")
    default:
      let language = Locale.preferredLanguages.first ?? "es"
      return Locale(identifier: language)
    }
  }

  static var currentLocale: Locale {
    locale(for: UserDefaults.standard.string(forKey: preferenceKey) ?? system)
  }

  static func resetAfterClosingFamily(succeeded: Bool, defaults: UserDefaults = .standard) {
    guard succeeded else { return }
    defaults.removeObject(forKey: preferenceKey)
  }

  static func text(_ key: String, locale: Locale = currentLocale) -> String {
    let language = locale.language.languageCode?.identifier == "en" ? "en" : "es"
    guard let path = Bundle.main.path(forResource: language, ofType: "lproj"),
      let bundle = Bundle(path: path)
    else { return key }
    return bundle.localizedString(forKey: key, value: key, table: nil)
  }

  static func format(_ key: String, _ arguments: CVarArg...) -> String {
    String(format: text(key), locale: currentLocale, arguments: arguments)
  }
}
