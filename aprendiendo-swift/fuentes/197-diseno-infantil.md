# Nuevo diseño infantil en iPhone y iPad

## Cambios solicitados y aplicados

El creador aprobó las propuestas visuales y pidió llevarlas a la app con tres cuidados: que el resultado se parezca a las imágenes, que los fondos no aumenten el peso y que no se rompa lo existente. También pidió ejecutar las pruebas configuradas.

- **Aplicado:** las pantallas de administrador y miembro con propuesta usan el nuevo diseño en iPhone y iPad.
- **Aplicado:** dibujo por meta, dibujos por concepto, importes y conceptos rápidos, plan por semanas, metas en Inicio del administrador en iPad y resumen al completar una meta.
- **Aplicado:** los paisajes se dibujan con código; no se agregó ninguna imagen al paquete.
- **No incluido:** recuperar acceso, crear alcancía, detalle de un movimiento, familia y miembros, notificaciones, sincronización y PIN no tenían propuesta y conservan su diseño.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  Design/                        Piezas visuales comunes (nuevo)
    DreamTheme.swift             Colores, letras, botones y tarjetas
    DreamScreen.swift            Encabezado y contenido deslizable
    DreamLandscape.swift         Cielo, colinas, árboles y nubes
    DreamArtwork.swift           Dibujo que corresponde a cada nombre
    DreamAvatar.swift            Avatares y personajes sin fondo blanco
    DreamCards.swift             Tarjetas de alcancía, meta y movimiento
    GoalTrail.swift              Camino hacia la meta
    MovementFormParts.swift      Importe, conceptos y saldo resultante
    BankDetailScreen.swift       Composición del detalle de alcancía
    HomeNavigation.swift         Barra flotante y panel lateral
    OutlinedTitle.swift          Títulos con contorno
  HomeDashboardView.swift        Inicio de ambos roles (nuevo)
  HomeView.swift                 Navegación entre secciones
  FamilyBank.swift               Datos del catálogo familiar
  SavingsGoal.swift              Reglas y plan semanal de una meta
AlcanciaTests/
  DreamDesignTests.swift         Pruebas del diseño (nuevo)
```

## Mapa de funciones

- **Design:** Reúne las piezas para que ambos roles y dispositivos se vean iguales.
- **HomeDashboardView:** Muestra saludo, dinero, acciones, metas y actividad.
- **Formularios:** Calculan el saldo resultante antes de guardar, sin guardarlo.
- **FamilyBank:** Conserva el dibujo elegido como un dato opcional.
- **DreamDesignTests:** Comprueba cálculos y compatibilidad con datos anteriores.

## Fondos sin peso adicional

Ruta: Alcancia/Design/DreamLandscape.swift · style-guides/swift.md: vistas pequeñas y nombres claros

El paisaje es un dibujo vectorial. Se adapta a cualquier tamaño y no ocupa espacio como imagen. Solo se vuelve a dibujar cuando cambia el tamaño.

```swift
/// Paisaje dibujado con código. No añade imágenes al paquete de la app.
struct DreamLandscape: View {
  var horizon = 0.62
  var top = Color(hex: 0x8CCBFF)
  var low = Color(hex: 0xE3F5FF)
  var showsSun = true
  var showsTrees = true
  var showsClouds = true
  var showsFlowers = false

  var body: some View {
    Canvas { context, size in draw(in: &context, size: size) }
      .accessibilityHidden(true)
      .allowsHitTesting(false)
  }
```

## Camino hacia la meta

Ruta: Alcancia/Design/GoalTrail.swift · style-guides/swift.md: separar cálculo y presentación

El personaje se coloca según el progreso real. Al llegar se detiene antes del dibujo, para que los dos se vean.

```swift
  /// Detiene al personaje justo antes del dibujo para que ambos se vean al llegar.
  static func characterPosition(
    at progress: Double, points: [CGPoint], clearance: CGFloat
  ) -> CGPoint {
    let limit = points[points.count - 1].x - clearance
    let current = position(at: progress, points: points)
    guard current.x > limit else { return current }
    let steps = 96
    for step in stride(from: steps, through: 0, by: -1) {
      let candidate = position(at: Double(step) / Double(steps), points: points)
      if candidate.x <= limit { return candidate }
    }
    return points[0]
  }
```

## Dibujo de la meta

Ruta: Alcancia/FamilyBank.swift · style-guides/swift.md: tipos opcionales explícitos

El campo es opcional para que las metas guardadas por versiones anteriores se sigan leyendo. Solo se aceptan dibujos de la lista de la app. Las reglas de permiso no cambiaron.

```diff
@@ -29,2 +29,4 @@
       var completedByMember: Bool
+      /// Opcional para leer las metas guardadas por versiones anteriores.
+      var symbol: String? = nil
     }
@@ -40,2 +42,3 @@
       var date: Date? = nil
+      var symbol: String? = nil
 
@@ -48,2 +51,3 @@
         date = draft?.targetDate
+        symbol = draft?.symbol
       }
@@ -184,3 +188,4 @@
             id: change.goalID, name: name, target: target, targetDate: change.date,
-            reached: balance >= target, completed: false, completedByMember: false))
+            reached: balance >= target, completed: false, completedByMember: false,
+            symbol: DreamArtwork.validatedGoalSymbol(change.symbol)))
         } else {
@@ -190,2 +195,6 @@
           goals[index].targetDate = change.date
+          // Una versión anterior no envía el dibujo: se conserva el que había.
+          if let symbol = DreamArtwork.validatedGoalSymbol(change.symbol) {
+            goals[index].symbol = symbol
+          }
         }
```

## Plan por semanas

Ruta: Alcancia/SavingsGoal.swift · style-guides/swift.md: funciones con un solo propósito

El último paso se recorta para terminar exactamente en el precio. Los importes siguen siendo enteros.

```swift
  /// Reparte lo que falta por semanas. El último paso termina en el objetivo.
  func weeklySteps(
    limit: Int = 60, from now: Date = .now, calendar: Calendar = .current
  ) -> [WeeklyStep] {
    guard !completed, remaining > 0, let targetDate,
      let plan = weeklyPlan(from: now, calendar: calendar)
    else { return [] }
    let start = calendar.startOfDay(for: now)
    let end = calendar.startOfDay(for: targetDate)
    var total = max(0, available)
    var steps: [WeeklyStep] = []
    for week in 1...min(plan.weeks, limit) where total < target {
      let amount = min(plan.amount, target - total)
      total += amount
      let date = calendar.date(byAdding: .day, value: week * 7, to: start) ?? end
      steps.append(WeeklyStep(id: week, date: min(date, end), amount: amount, total: total))
    }
    return steps
  }
```

## Concepto escrito en un depósito

Ruta: Alcancia/DepositConceptPicker.swift · style-guides/swift.md: validar la entrada

```diff
@@ -11,2 +11,8 @@ enum DepositConcepts {
 
+  /// Admite los conceptos de la lista y uno escrito para este depósito.
+  static func isValid(_ concept: String) -> Bool {
+    let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
+    return (1...120).contains(name.count) && name.rangeOfCharacter(from: .newlines) == nil
+  }
+
   static func custom(from data: Data?) -> [String] {
@@ -57,12 +63,35 @@ private struct DepositConceptOptions: View {
```

## Letra redondeada

Ruta: Alcancia/AlcanciaApp.swift · style-guides/swift.md: configuración en un solo lugar

```diff
@@ -12,2 +12,3 @@ struct AlcanciaApp: App {
         .preferredColorScheme(.light)
+        .fontDesign(.rounded)
     }
```

## Pruebas

Ruta: AlcanciaTests/DreamDesignTests.swift · style-guides/swift.md: pruebas con nombres descriptivos

La meta sin dibujo se lee igual y recibe el que sugiere su nombre. El código `1F6FC` corresponde al dibujo de un patín.

```swift
  func testGoalsSavedBeforeDrawingsStillDecode() throws {
    let id = UUID().uuidString
    let old = """
      {"id":"\(id)","name":"Patines","target":500,"reached":false,\
      "completed":false,"completedByMember":false}
      """
    let goal = try JSONDecoder().decode(FamilyBank.Goal.self, from: Data(old.utf8))
    XCTAssertNil(goal.symbol)
    XCTAssertEqual(DreamArtwork.goalSymbol(name: goal.name, chosen: goal.symbol), "\u{1F6FC}")
  }
```

- **Pruebas del esquema Alcancia:** 33 ejecutadas, 0 fallos (27 anteriores y 6 nuevas).
- **Pruebas del paquete de autorización:** 13 ejecutadas, 0 fallos.
- **Compilaciones Debug y Release:** Correctas.
- **Catálogo de imágenes:** 5.7 MB, sin cambio.
- **Paquete comprimido sin firmar:** De 8.9 a 9.4 MB, por código.

En los simuladores de iPad e iPhone, con la misma familia de prueba, se registraron depósitos y un gasto, y se creó y completó una meta. Los cambios llegaron de un dispositivo al otro, incluido el dibujo elegido.

## Capturas reales del simulador

![Resumen de iPhone](../../design/mockups/fase-1/infantil-resumen-iphone-simulador.png)

![Resumen de iPad](../../design/mockups/fase-1/infantil-resumen-ipad-simulador.png)

## Límites y trabajo pendiente

Las pruebas locales y los simuladores no sustituyen la validación en dispositivos reales. Falta comprobar la sincronización del dibujo de una meta entre dos cuentas en CloudKit Production, VoiceOver, texto grande y multitarea en iPad. Si una versión anterior de la app edita una meta del catálogo, el dibujo elegido puede perderse; la meta y el dinero no cambian.
