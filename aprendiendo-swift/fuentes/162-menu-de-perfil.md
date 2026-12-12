# Menú del perfil del administrador

## Cambios solicitados y aplicados

El acceso a Mi perfil en Inicio del administrador usa un icono de tres rayas. El avatar de su alcancía sigue en el carrusel.

## Estructura visual del proyecto Xcode

```text
Alcancia/
`-- HomeView.swift  Encabezado y acceso al perfil en ambos roles
```

## Mapa de archivos

El enlace al perfil usa la misma vista en Debug y Release. Solo cambia la etiqueta visual del enlace en el encabezado del administrador.

Ruta: Alcancia/HomeView.swift · Guía Swift, modificadores en líneas separadas

```diff
-              AdministratorAvatarView()
+          Image(systemName: "line.3.horizontal")
+            .font(.title2.weight(.semibold))
+            .frame(width: 56, height: 56)
+            .background(Color.purple.opacity(0.13), in: Circle())
```

El icono conserva un área táctil de 56 puntos y una etiqueta para VoiceOver. Al pulsarlo, el enlace abre Mi perfil.
