# Módulo 2: validación de identidad y vinculación

Estado: preparación; no hay autenticación, invitaciones ni sincronización reales.

## Objetivo y alcance

Vincular de manera explícita al administrador y a los miembros, sin asumir
que «En familia» proporciona a la app la lista de integrantes. Una identidad
verificada debe asociarse a una familia y a permisos concretos. El nombre y el
avatar son datos de presentación, no credenciales.

## Hallazgos de Apple

- Un participante con permiso de escritura puede modificar o eliminar los
  registros incluidos en la compartición. La escritura compartida directa no
  garantiza por sí sola el historial inmutable ni los permisos de la app.
  [Participantes de CKShare](https://developer.apple.com/documentation/cloudkit/ckshare/participant)
- Una compartición privada requiere participantes autorizados y una cuenta
  iCloud activa. La aceptación y revocación deben probarse con cuentas distintas.
- Para configurar CloudKit, Apple indica que se verifique una membresía activa
  del Apple Developer Program. La instalación local con Xcode, por sí sola, no
  demuestra que el equipo disponga de esa capacidad.
  [Activar CloudKit](https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app)

## Prueba técnica pendiente

Usar un contenedor y datos de prueba aislados, sin nombres, fotos ni datos
familiares reales. Registrar versión, fecha y resultado sin almacenar
identificadores de cuentas. Probar con al menos dos cuentas iCloud distintas;
agregar una cuenta infantil solo después de validar sus requisitos y la
participación de su responsable.

1. Comprobar disponibilidad de iCloud, configuración y capacidad del equipo.
2. Crear una compartición privada de prueba y enviar el enlace mediante el
   sistema de Apple; comprobar aceptación, reinstalación y acceso revocado.
3. Verificar que una cuenta no invitada no lea los registros, incluso con un
   enlace reenviado. Repetir con una segunda familia de prueba.
4. Con permiso de lectura, intentar crear, editar y borrar registros; registrar
   los resultados. Confirmar que la interfaz no se usa como control de seguridad.
5. Con permiso de escritura, intentar modificar o borrar registros ajenos y
   contrastar los resultados con la documentación de Apple. No usar datos reales.
6. Comprobar acceso tras revocación y cambio de cuenta; documentar el impacto
   de copias previamente descargadas y las limitaciones de recuperación.
7. Evaluar un mecanismo gratuito de confianza que valide gastos del miembro sin
   dar escritura libre al historial. Definir también disponibilidad, coste,
   protección de datos y operación sin conexión antes de elegirlo.

## Criterios de salida

Las pruebas deben mostrar aislamiento entre familias, vinculación y revocación
efectivas, y una forma verificable de autorizar cada operación sin permitir
alterar el historial. Si alguna garantía falla, conservar el resultado y no
presentar el módulo como terminado. Los permisos de cuentas infantiles y el
flujo de instalación desde una invitación necesitan validación independiente.
