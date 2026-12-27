# Celebración nativa y análisis de tamaño

## Cambios solicitados y aplicados

Se investigaron formas de reducir el tamaño sin borrar recursos ni funciones y se recreó la celebración con SwiftUI. El cofre aprobado se acompaña de confeti, banderines, moneda y texto adaptado al idioma. Para conservar el sonido, se separó el audio del video proporcionado. El video original permanece en el proyecto, pero el target incluye el audio y no incluye el video. Las demás optimizaciones propuestas esperan decisión.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                   Versión, target y exclusión del video
Alcancia/
  GoalDetailExampleView.swift         Condición para mostrar la celebración
  GoalCelebrationView.swift           Animación nativa y reproducción del audio
  Localizable.xcstrings                Mensajes de celebración por idioma
  Assets.xcassets/                    Cofre aprobado y demás imágenes
  Resources/
    celebracion-meta.mp4               Video original conservado fuera del paquete
    celebracion-meta.m4a               Audio incluido en la aplicación
AlcanciaTests/AlcanciaTests.swift      Prueba de renderizado y recursos
```

## Mapa y explicación

### Nueva animación

Ruta: Alcancia/GoalCelebrationView.swift · style-guides/swift.md: componentes pequeños y nombres claros

El archivo es nuevo, por eso el código aparece en negro. TimelineView actualiza la posición de los elementos, Canvas dibuja banderines y confeti y AVPlayer reproduce el audio que proporcionó el creador. La vista se cierra automáticamente y no modifica saldos.

```swift
import AVKit
import SwiftUI

/// Celebración nativa con el audio separado del video proporcionado.
struct GoalCelebrationView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var startedAt = Date.now
  @State private var player: AVPlayer?

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1.0 / 24.0)) { timeline in
      let elapsed = max(0, timeline.date.timeIntervalSince(startedAt))
      GeometryReader { geometry in
        ZStack {
          Color(red: 1, green: 0.97, blue: 0.89).ignoresSafeArea()
          CelebrationConfetti(elapsed: elapsed)
            .ignoresSafeArea()
            .accessibilityHidden(true)
          VStack {
            CelebrationBunting().frame(height: 68)
            Spacer()
          }
          .ignoresSafeArea()
          .accessibilityHidden(true)

          VStack(spacing: 12) {
            Spacer(minLength: 20)
            Text("¡META\nCOMPLETADA!")
              .font(.system(size: min(geometry.size.width * 0.105, 43), weight: .heavy, design: .rounded))
              .multilineTextAlignment(.center)
              .foregroundStyle(Color(red: 1, green: 0.79, blue: 0.19))
              .shadow(color: .brown.opacity(0.9), radius: 1, y: 3)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 13)
              .background(
                LinearGradient(colors: [.orange, .purple], startPoint: .leading, endPoint: .trailing),
                in: RoundedRectangle(cornerRadius: 20))
              .padding(.horizontal, 25)

            Text("¡Sigue ahorrando!")
              .font(.system(size: min(geometry.size.width * 0.06, 25), weight: .heavy, design: .rounded))
              .foregroundStyle(Color(red: 0.48, green: 0.25, blue: 0.09))

            ZStack {
              Circle()
                .fill(Color.yellow.opacity(0.22))
                .blur(radius: 20)
                .scaleEffect(0.9 + 0.08 * sin(elapsed * 2))
              Image("WelcomeChestTransparent")
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
              Image(systemName: "star.circle.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.yellow, .orange)
                .frame(width: min(geometry.size.width * 0.18, 76))
                .shadow(color: .yellow.opacity(0.8), radius: 12)
                .offset(y: -min(geometry.size.width * 0.13, 55) + 10 * sin(elapsed * 2))
                .rotation3DEffect(.degrees(elapsed * 90), axis: (x: 0, y: 1, z: 0))
                .accessibilityHidden(true)
            }
            .frame(width: min(geometry.size.width * 0.82, 400),
                   height: min(geometry.size.width * 0.82, 400))

            HStack {
              Text("🎉")
              Spacer()
              Text("🎉").scaleEffect(x: -1, y: 1)
            }
            .font(.system(size: min(geometry.size.width * 0.17, 70)))
            .padding(.horizontal, 20)
            .accessibilityHidden(true)
            Spacer(minLength: 20)
          }
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Celebración de meta completada")
    .accessibilityAction(.escape) { dismiss() }
    .task {
      startedAt = .now
      if let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "m4a") {
        let audioPlayer = AVPlayer(url: url)
        player = audioPlayer
        audioPlayer.play()
      }
      try? await Task.sleep(for: .seconds(12))
      if !Task.isCancelled { dismiss() }
    }
    .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
      guard let item = notification.object as? AVPlayerItem,
        item === player?.currentItem else { return }
      dismiss()
    }
    .onDisappear { player?.pause() }
  }
}

private struct CelebrationBunting: View {
  private let colors: [Color] = [.teal, .orange, .pink, .blue, .yellow]

  var body: some View {
    Canvas { context, size in
      guard size.width > 0 else { return }
      var cord = Path()
      cord.move(to: .init(x: 0, y: 10))
      cord.addQuadCurve(to: .init(x: size.width / 2, y: 10),
                        control: .init(x: size.width / 4, y: 55))
      cord.addQuadCurve(to: .init(x: size.width, y: 10),
                        control: .init(x: size.width * 0.75, y: 55))
      context.stroke(cord, with: .color(.brown.opacity(0.45)), lineWidth: 2)
      for index in 0..<12 {
        let x = (CGFloat(index) + 0.5) * size.width / 12
        let arc = sin((x / size.width * 2 * .pi))
        let y = 10 + abs(arc) * 22
        var flag = Path()
        flag.move(to: .init(x: x - 10, y: y))
        flag.addLine(to: .init(x: x + 10, y: y))
        flag.addLine(to: .init(x: x, y: y + 23))
        flag.closeSubpath()
        context.fill(flag, with: .color(colors[index % colors.count]))
      }
    }
  }
}

private struct CelebrationConfetti: View {
  let elapsed: TimeInterval
  private let colors: [Color] = [.yellow, .orange, .pink, .teal, .blue, .purple]

  var body: some View {
    Canvas { context, size in
      for index in 0..<42 {
        let seed = Double((index * 37) % 101) / 101
        let horizontal = (Double(index * 53 % 101) / 101) * size.width
        let vertical = (seed * (size.height + 40) + elapsed * (30 + 35 * seed))
          .truncatingRemainder(dividingBy: size.height + 40) - 20
        let sway = 12 * sin(elapsed * 1.5 + Double(index))
        let rect = CGRect(x: horizontal + sway, y: vertical, width: 6 + seed * 5, height: 9)
        context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(colors[index % colors.count]))
      }
    }
  }
}
```

### GoalDetailExampleView.swift

Ruta: Alcancia/GoalDetailExampleView.swift · style-guides/swift.md: responsabilidad única y cambios verificables

El detalle conserva la decisión de mostrar la celebración y la alternativa para Reducir movimiento. Se retira el reproductor visual anterior.

```diff
@@ -1,3 +1,2 @@
-import AVKit
 import SwiftUI
 
@@ -218,64 +217,2 @@
   }
 }
-
-
-private struct GoalCelebrationView: View {
-  @Environment(\.dismiss) private var dismiss
-  @State private var player: AVPlayer?
-
-  var body: some View {
-    Group {
-      if let player {
-        FullScreenCelebrationPlayer(player: player)
-          .ignoresSafeArea()
-          .accessibilityLabel("Celebración de meta completada")
-      } else {
-        Color.black.ignoresSafeArea()
-      }
-    }
-    .task {
-      guard let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4") else {
-        dismiss()
-        return
-      }
-      let player = AVPlayer(url: url)
-      self.player = player
-      player.play()
-    }
-    .onReceive(
-      NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)
-    ) { notification in
-      guard let item = notification.object as? AVPlayerItem,
-        item === player?.currentItem else { return }
-      dismiss()
-    }
-    .onReceive(
-      NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime)
-    ) { notification in
-      guard let item = notification.object as? AVPlayerItem,
-        item === player?.currentItem else { return }
-      dismiss()
-    }
-    .onDisappear { player?.pause() }
-  }
-}
-
-private struct FullScreenCelebrationPlayer: UIViewRepresentable {
-  let player: AVPlayer
-
-  func makeUIView(context: Context) -> CelebrationPlayerView {
-    let view = CelebrationPlayerView()
-    view.playerLayer.videoGravity = .resizeAspectFill
-    view.playerLayer.player = player
-    return view
-  }
-
-  func updateUIView(_ view: CelebrationPlayerView, context: Context) {
-    view.playerLayer.player = player
-  }
-}
-
-private final class CelebrationPlayerView: UIView {
-  override class var layerClass: AnyClass { AVPlayerLayer.self }
-  var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
-}
```

### project.pbxproj

Ruta: Alcancia.xcodeproj/project.pbxproj · style-guides/swift.md: responsabilidad única y cambios verificables

Se conserva el video en disco, pero se excluye del target mediante una excepción. El número de compilación aumenta a 10 sin cambiar la versión 1.8.6.

```diff
@@ -35,7 +35,20 @@
 /* End PBXFileReference section */
 
+/* Begin PBXFileSystemSynchronizedBuildFileExceptionSet section */
+		F19200000000000000000001 /* Video original fuera del paquete */ = {
+			isa = PBXFileSystemSynchronizedBuildFileExceptionSet;
+			membershipExceptions = (
+				Resources/celebracion-meta.mp4,
+			);
+			target = A00000000000000000000002 /* Alcancia */;
+		};
+/* End PBXFileSystemSynchronizedBuildFileExceptionSet section */
+
 /* Begin PBXFileSystemSynchronizedRootGroup section */
 		A0000000000000000000000A /* Alcancia */ = {
 			isa = PBXFileSystemSynchronizedRootGroup;
+			exceptions = (
+				F19200000000000000000001 /* Video original fuera del paquete */,
+			);
 			path = Alcancia;
 			sourceTree = "<group>";
@@ -307,5 +320,5 @@
 				CODE_SIGN_ENTITLEMENTS = Alcancia/Alcancia.entitlements;
 				CODE_SIGN_STYLE = Automatic;
-				CURRENT_PROJECT_VERSION = 9;
+				CURRENT_PROJECT_VERSION = 10;
 				DEVELOPMENT_TEAM = Z22XSK9R47;
 				GENERATE_INFOPLIST_FILE = YES;
@@ -331,5 +344,5 @@
 				CODE_SIGN_ENTITLEMENTS = Alcancia/Alcancia.entitlements;
 				CODE_SIGN_STYLE = Automatic;
-				CURRENT_PROJECT_VERSION = 9;
+				CURRENT_PROJECT_VERSION = 10;
 				DEVELOPMENT_TEAM = Z22XSK9R47;
 				GENERATE_INFOPLIST_FILE = YES;
```

### AlcanciaTests.swift

Ruta: AlcanciaTests/AlcanciaTests.swift · style-guides/swift.md: responsabilidad única y cambios verificables

Se comprueba que la vista pueda renderizarse, el cofre y el audio estén incluidos y el video no esté en el paquete.

```diff
@@ -8,4 +8,20 @@
 @MainActor
 final class AlcanciaTests: XCTestCase {
+  func testNativeGoalCelebrationRendersWithExistingChest() throws {
+    XCTAssertNotNil(UIImage(named: "WelcomeChestTransparent"))
+    XCTAssertNotNil(Bundle.main.url(forResource: "celebracion-meta", withExtension: "m4a"))
+    XCTAssertNil(Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4"))
+    XCTAssertEqual(
+      AppLanguage.text("¡META\nCOMPLETADA!", locale: Locale(identifier: "en_US")),
+      "GOAL\nCOMPLETE!")
+    let renderer = ImageRenderer(content: GoalCelebrationView())
+    renderer.proposedSize = ProposedViewSize(width: 390, height: 844)
+    let image = try XCTUnwrap(renderer.uiImage)
+    let attachment = XCTAttachment(image: image)
+    attachment.name = "Celebración nativa SwiftUI"
+    attachment.lifetime = .keepAlways
+    add(attachment)
+  }
+
   func testLanguageSelectionAndEnglishTranslations() {
     XCTAssertEqual(AppLanguage.locale(for: "en").identifier, "en_US")
```

### Audio y tamaños

Ruta: Alcancia/Resources/celebracion-meta.m4a · recurso nuevo derivado del video proporcionado

El audio se extrajo con `avconvert` de Apple. La copia incluida ocupa 163,760 bytes; el video conservado ocupa 5,638,486 bytes. Otra copia del audio se guarda en `design/assets/audio/`. Esta comparación de archivos no predice exactamente la descarga final de TestFlight.

Ruta: Alcancia/Localizable.xcstrings · style-guides: textos sencillos en ambos idiomas

Los textos nuevos tienen traducciones en inglés. Se presentan en negro porque son entradas nuevas.

```json
{ "¡Sigue ahorrando!": "Keep saving!", "¡META\nCOMPLETADA!": "GOAL\nCOMPLETE!" }
```

## Vista de la celebración

Esta imagen muestra la vista SwiftUI real renderizada por la prueba en el simulador, configurado en inglés.

![Celebración nativa](../../design/mockups/fase-1/celebracion-nativa-simulador.png)

## Recomendaciones pendientes de decisión

Medir con el reporte de tamaño de App Store Connect, revisar las cinco imágenes de propuestas incluidas en el paquete y comprimir activos si conservan calidad. No se excluyeron las imágenes de propuestas ni se eliminaron archivos. Las funciones sin conexión no deben depender de una descarga posterior.

## Verificación

La prueba automatizada verifica la presentación y los recursos. Es necesario revisar la animación, el sonido, el cierre automático, Reducir movimiento y el tamaño final en un iPhone antes de distribuir esta versión.
