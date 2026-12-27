# Idioma en los perfiles y avisos

## Cambios solicitados y aplicados

Se integró un selector en ambos perfiles, que permite seguir el iPhone, usar español o usar inglés. La elección se guarda en el dispositivo. Se incorporaron traducciones preliminares, avisos y formato de fechas y números. El inglés todavía requiere completar textos dinámicos, revisar los recorridos y probar las notificaciones en dispositivos reales; no debe considerarse listo para distribución.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                 Idiomas incluidos en la compilación
Alcancia/
  AppLanguage.swift                 Preferencia y traducción fuera de SwiftUI
  AlcanciaApp.swift                 Aplica el idioma elegido a las pantallas
  ProfileExampleView.swift          Selector para ambos roles
  Localizable.xcstrings             Catálogo en español e inglés
  HomeView.swift                    Saludos y fechas
  FamilySystemNotifications.swift  Mensajes nativos y recordatorios
  LocalMovementWorkspaceView.swift Avisos de movimientos
  FamilyOnboardingView.swift        Títulos del registro
  MovementWorkspace.swift           Formato de montos
  FamilyHistoryView.swift           Fechas del historial familiar
  PersonalHistoryView.swift         Fechas del historial personal
  LocalMovementLedger.swift         Errores de movimientos
  LocalSavingsGoals.swift           Errores de metas
  FamilyBank.swift                  Errores de alcancías
  FamilyLedgerSync.swift            Errores de sincronización
AlcanciaTests/AlcanciaTests.swift   Pruebas de idioma y lógica existente
```

## Mapa y explicación de archivos

### Preferencia de idioma

Ruta: Alcancia/AppLanguage.swift · style-guides/swift.md: nombres claros y funciones pequeñas

El valor `system` usa el idioma preferido del iPhone. Los valores `es` y `en` representan elecciones explícitas. `text` busca una clave en el paquete del idioma elegido; `format` conserva los nombres como argumentos de las frases y no los traduce. El archivo es nuevo y se presenta en negro.

```swift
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
```

### AlcanciaApp.swift

Ruta: Alcancia/AlcanciaApp.swift · style-guides/swift.md: formato y nombres descriptivos

La preferencia se aplica al entorno de SwiftUI, por lo que las pantallas pueden actualizar sus etiquetas.

```diff
 struct AlcanciaApp: App {
   @UIApplicationDelegateAdaptor(CloudShareAppDelegate.self) private var appDelegate
+  @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.system
 
   var body: some Scene {
     WindowGroup {
       FamilySessionView()
+        .environment(\.locale, AppLanguage.locale(for: language))
         .preferredColorScheme(.light)
     }
```

### ProfileExampleView.swift

Ruta: Alcancia/ProfileExampleView.swift · style-guides/swift.md: formato y nombres descriptivos

El selector se muestra en el perfil compartido por administrador y miembro, y AppStorage conserva la preferencia.

```diff
   @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
   @Environment(\.dismiss) private var dismiss
+  @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.system
   @State private var name: String
   @State private var showingSaved = false
       }
       if let profileDetails { profileDetails() }
+      Section {
+        Picker("Idioma", selection: $language) {
+          Text("Idioma del iPhone").tag(AppLanguage.system)
+          Text("Español").tag("es")
+          Text("English (United States)").tag("en")
+        }
+      }
       if let familyManagement {
         Section {
```

### FamilySystemNotifications.swift

Ruta: Alcancia/FamilySystemNotifications.swift · style-guides/swift.md: formato y nombres descriptivos

Los títulos y cuerpos seleccionan explícitamente el paquete del idioma, incluso fuera de las vistas. Los avisos ya programados pueden conservar su idioma hasta reprogramarse.

```diff
       var title: String {
         switch self {
-        case .memberJoined: return "Un miembro se unió a la familia"
-        case .depositReceived: return "Recibiste un depósito"
-        case .memberExpense: return "Un miembro registró un gasto"
-        case .goalReached: return "Ya tienes suficiente para una meta"
-        case .goalCompleted: return "¡Completaste una meta!"
-        case .allowanceReminder: return "Hoy toca tu mesada"
+        case .memberJoined:
+          return AppLanguage.text("Un miembro se unió a la familia")
+        case .depositReceived:
+          return AppLanguage.text("Recibiste un depósito")
+        case .memberExpense:
+          return AppLanguage.text("Un miembro registró un gasto")
+        case .goalReached:
+          return AppLanguage.text("Ya tienes suficiente para una meta")
+        case .goalCompleted:
+          return AppLanguage.text("¡Completaste una meta!")
+        case .allowanceReminder:
+          return AppLanguage.text("Hoy toca tu mesada")
         }
       }
       guard await hasAlertPermission(), isActive() else { return }
       let date = DateComponents(hour: 9, minute: 0, weekday: weekday)
-      let body = "Recuerda pedir tu mesada para «\(bankName)»."
+      let body = AppLanguage.format("Recuerda pedir tu mesada para «%@».", bankName)
       let requests = await center.pendingNotificationRequests()
       guard isActive(), !Task.isCancelled else { return }
           let preview: String
           if let completedGoal, event == .memberExpense {
-            preview = "Se completó la meta «\(completedGoal.name)» en la alcancía de \(bank.displayName)."
+            preview = AppLanguage.format(
+              "Se completó la meta «%@» en la alcancía de %@.", completedGoal.name, bank.displayName)
           } else if event == .memberExpense {
-            preview = "Se registró un gasto en la alcancía de \(bank.displayName)."
+            preview = AppLanguage.format("Se registró un gasto en la alcancía de %@.", bank.displayName)
           } else {
-            preview = "Se registró un depósito en «\(bank.displayName)»."
+            preview = AppLanguage.format("Se registró un depósito en «%@».", bank.displayName)
           }
           let posted = await schedule(
               let posted = await schedule(
                 .goalReached, id: id, reportExisting: false,
-                preview: "«\(goal.name)» en «\(bank.displayName)».",
+                preview: AppLanguage.format("«%@» en «%@».", goal.name, bank.displayName),
                 isEnabled: { isEnabled(.goalReached) },
                 canDeliver: canDeliver)
               let posted = await schedule(
                 .goalCompleted, id: id, reportExisting: false,
-                preview: "Completaste «\(goal.name)» en «\(bank.displayName)».",
+                preview: AppLanguage.format("Completaste «%@» en «%@».", goal.name, bank.displayName),
                 isEnabled: { isEnabled(.goalCompleted) },
                 canDeliver: canDeliver)
```

### HomeView.swift

Ruta: Alcancia/HomeView.swift · style-guides/swift.md: formato y nombres descriptivos

Los saludos y las fechas toman el idioma seleccionado. Los nombres de la familia permanecen sin traducir.

```diff
     let greeting: String
     switch hour {
-    case 5..<12: greeting = "Buenos días"
-    case 12..<19: greeting = "Buenas tardes"
-    default: greeting = "Buenas noches"
+    case 5..<12: greeting = AppLanguage.text("Buenos días")
+    case 12..<19: greeting = AppLanguage.text("Buenas tardes")
+    default: greeting = AppLanguage.text("Buenas noches")
     }
     let name = workspace == nil ? "Fernando" : administratorName
       HStack(alignment: .top, spacing: 12) {
         VStack(alignment: .leading, spacing: 4) {
-          Text(memberName.map { "Hola, " + $0 } ?? "Hola")
-            .font(.largeTitle.bold())
+          Group {
+            if let memberName {
+              Text("Hola, \(memberName)")
+            } else {
+              Text("Hola")
+            }
+          }
+          .font(.largeTitle.bold())
           Text("Tu alcancía").font(.title3).foregroundStyle(.secondary)
         }
         }
         .buttonStyle(.plain)
-        .accessibilityLabel(memberName.map { "Abrir perfil de " + $0 } ?? "Abrir mi perfil")
+        .accessibilityLabel(memberName.map {
+          AppLanguage.format("Abrir perfil de %@", $0)
+        } ?? AppLanguage.text("Abrir mi perfil"))
       }
       if workspace?.personalBankAvailable != false {
   var isPending = false
   var date: Date? = nil
-  private static let shortDate: DateFormatter = {
+  private static var shortDate: DateFormatter {
     let formatter = DateFormatter()
-    formatter.locale = Locale(identifier: "es")
+    formatter.locale = AppLanguage.currentLocale
     formatter.dateFormat = "dd-MMM-yy"
     return formatter
-  }()
+  }
 
   var body: some View {
```

### Catálogo y datos guardados

Ruta: Alcancia/Localizable.xcstrings · style-guides: claridad y consistencia

Se agregaron traducciones en inglés asociadas a cada texto de origen. Los marcadores como `%@` reciben valores sin modificar los nombres o conceptos que escribió la familia.

```diff
+  "Poner dinero": "Add money"
+  "Anotar un gasto": "Record spending"
```

Ruta: Alcancia/LocalMovementLedger.swift · style-guides/swift.md: mensajes precisos

Los errores de movimientos consultan el mismo idioma seleccionado sin cambiar las reglas del saldo o los permisos.

```diff
-        case .invalidMovement: return "Escribe un importe válido y un concepto."
+        case .invalidMovement: return AppLanguage.text("Escribe un importe válido y un concepto.")
```

Ruta: Alcancia/MovementWorkspace.swift · style-guides/swift.md: formato legible

El importe sigue usando la moneda de la alcancía; solo cambia la presentación del número según el idioma elegido.

```diff
-    let value = (Decimal(minorUnits) / 100).formatted(.number.precision(.fractionLength(0...2)))
+    let value = (Decimal(minorUnits) / 100).formatted(
+      .number.locale(AppLanguage.currentLocale).precision(.fractionLength(0...2)))
```

## Pruebas y pendiente

Se verifica que el español y el inglés devuelvan las etiquetas esperadas, y que el nombre de una alcancía se conserve al formar un aviso. Deben comprobarse todos los recorridos en ambos idiomas: aún hay errores y textos dinámicos que pueden quedar en español.

Ruta: tooling/audit_localization.py · style-guides: validaciones claras

La revisión reconoce también marcadores enteros como `%lld`, usados para cantidades. Estos marcadores no deben desaparecer de una traducción.

```diff
-FORMAT = re.compile(r"%(?:\d+\$)?(?:@|[diuf])")
+FORMAT = re.compile(r"%(?:\d+\$)?(?:@|(?:ll|l|z)?[diuf])")
```
