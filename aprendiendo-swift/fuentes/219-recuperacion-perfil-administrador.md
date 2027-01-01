# Recuperación del perfil del administrador

## Problema

La prueba de TestFlight no recuperó año, apodo y avatar. En CloudKit se vio
que el tipo `FamilyPrivatePreferences` existe en Development pero aún no en
Production. El apodo y el retrato tampoco estaban en ese registro privado.

## Mapa

```text
Alcancia/FamilyPreferenceSync.swift     Preferencias privadas y cola local
Alcancia/MemberProfilePhoto.swift       Elección de avatar en diseño infantil
Alcancia/Classic/ClassicMemberProfilePhoto.swift  Avatar del diseño sencillo
Alcancia/FamilyOnboardingView.swift     Datos del perfil
Alcancia/FamilyAccessView.swift         Alta y sincronización de familia
AlcanciaTests/FamilyPreferenceSyncTests.swift  Persistencia local
```

## Cambio de código

Ruta: Alcancia/FamilyPreferenceSync.swift · style-guides/swift.md

```diff
+ Guardar apodo y foto en un registro privado separado por compatibilidad.
+ Conciliar cada cambio con su fecha y conservar la cola local sin conexión.
+ Aplicar los datos recuperados a la familia y cuenta correctas.
```

Las vistas usan una imagen neutra hasta que se recupera el retrato. Los datos
que no llegaron a iCloud antes de borrar la app no se pueden reconstruir.

## Validación pendiente

Revisar el despliegue completo que ofrece CloudKit: crea el tipo privado,
añade `quickAmounts` y modifica índices y roles. Tras desplegar, actualizar la
beta, guardar el perfil y confirmar la sincronización antes de reinstalar.
Comprobar el perfil con la misma cuenta y repetir con otra familia y cuenta.
No borrar la app mientras haya cambios pendientes.
