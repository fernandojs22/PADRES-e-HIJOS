# Aplicar cambios de perfil

## Cambios solicitados y aplicados

Ambos roles guardan los datos del perfil con el botón azul Aplicar cambios. El miembro solo ve Abrir Configuración de iOS en la pantalla de notificaciones.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyOnboardingView.swift        Edita y aplica los datos del perfil
|-- LocalMovementWorkspaceView.swift  Actualiza el saludo guardado
`-- FamilySystemNotifications.swift   Presenta los ajustes según el rol
```

## Mapa de archivos

La edición de género y fecha se mantiene temporal hasta pulsar Aplicar cambios. El administrador guarda también su nombre para el saludo. Al terminar, la pantalla vuelve a Inicio.

Ruta: Alcancia/FamilyOnboardingView.swift · Guía Swift, modificadores en líneas separadas

```diff
-      .onChange(of: profile.gender) { _, _ in save() }
+      Button("Aplicar cambios", systemImage: "checkmark.circle.fill", action: save)
+        .buttonStyle(PrimaryActionButtonStyle())
+        .listRowBackground(Color.clear)
```

El miembro puede abrir los ajustes del sistema desde su pantalla. La configuración de avisos de la familia corresponde al administrador.
