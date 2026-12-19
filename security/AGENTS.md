# Seguridad de Alcancía Familiar

## Principios no negociables

- La aplicación gestiona dinero ficticio, pero los controles deben tratar los
  datos familiares e infantiles como datos sensibles.
- No confiar en el rol, el identificador de alcancía, el importe ni el saldo que
  envíe un cliente. Verificar identidad, pertenencia al hogar y autorización
  para cada operación en un componente de confianza.
- Un miembro puede leer su alcancía, metas y movimientos propios y solicitar
  gastos manuales para ella. También puede consultar el saldo y movimientos de
  las alcancías compartidas a las que fue autorizado. Cotitular permite
  solicitar depósitos en la propia y depósitos y gastos en las compartidas
  autorizadas. El buzón privado recibe las solicitudes y el historial conserva
  el permiso de lectura. Un administrador solo opera las
  alcancías y administra las metas autorizadas de su familia. La edad o el parentesco no conceden
  permisos automáticamente.
- Aprobar una solicitud de Cotitular con el permiso vigente y una revisión
  condicional del registro familiar, en una escritura atómica de su zona.
  Validar autoría y contenido del comprobante al recuperar la aprobación.
  Si la revocación gana, las solicitudes sin aprobación del permiso anterior
  caducan. Una aprobación anterior puede publicarse una vez, previa
  validación de generación y saldo.
- Registrar movimientos como libro mayor inmutable. Corregir con una entrada
  compensatoria vinculada al movimiento original; no editar ni eliminar
  historial financiero como corrección. El borrado integral de los datos de
  una familia en Debug o Release requiere verificar al propietario y su
  familia activa, confirmación permanente y una nueva generación que
  descarte las copias anteriores. Mantener el aislamiento de las otras
  familias y proteger las comparticiones y credenciales.
- Guardar los importes en unidades menores enteras. Validar que todo importe
  sea positivo, tenga límite razonable y que el tipo de movimiento sea válido.

## CloudKit y autorización

CloudKit permite sincronización y compartición, pero sus permisos no constituyen
por sí solos una política completa de roles de administrador y miembro. Un
participante con escritura puede modificar o borrar registros compartidos. Antes
de implementar el esquema, realizar una prueba técnica y revisar cómo proteger
cada escritura:

1. Evaluar zonas y comparticiones con pruebas negativas para créditos no
   autorizados, acceso a otras alcancías y alteración del historial.
2. Si no satisfacen las garantías, evaluar un componente de confianza gratuito
   o acordar un cambio de reglas. No depender de una suscripción para el nivel
   básico ni asumir que una solución concreta ya es viable.

## Funciones avanzadas y transición

- Supabase solo se activa con las funciones avanzadas y autorización explícita.
  Solo el administrador vincula una cuenta; los miembros usan CloudKit y copias
  locales. Aplicar controles de acceso por familia y alcancía en cada servicio
  y base de datos, con pruebas negativas; no confiar solo en la interfaz.
- Validar la suscripción en el servicio antes de habilitar funciones de pago.
  Proteger las credenciales privilegiadas fuera de las apps y del panel web.
- El puente del iPhone administrador debe conciliar cambios bidireccionales entre
  CloudKit y Supabase de forma autenticada e idempotente. Definir autoridad,
  validación, conflictos y estado pendiente para evitar duplicados o pérdida de
  movimientos; nunca asumir entrega inmediata. Probar sincronizaciones repetidas,
  operaciones simultáneas, interrupciones y dispositivos desconectados.
- La migración y el regreso al nivel básico requieren verificar el historial y
  resolver operaciones pendientes antes de confirmar la transición.
- Para Alexa, validar tokens y permisos en el servicio, y revisar las normas de
  cuentas y dispositivos infantiles antes de habilitar el registro por voz.

No exponer tokens, claves de servidor, contenedores privados ni secretos en la
aplicación, archivos de configuración versionados, logs o capturas. Usar
Keychain solo para material local de sesión que realmente sea necesario.

## Privacidad infantil

- Minimizar datos: nombre mostrado o apodo, sin dirección, fecha de nacimiento,
  ubicación, contactos ni fotografía por defecto.
- No incluir analítica, publicidad, rastreadores ni SDK de terceros sin una
  revisión explícita de privacidad infantil y consentimiento apropiado.
- Los registros y errores no deben contener nombres completos, descripciones
  de gastos, identificadores de CloudKit ni saldos.
- Definir flujos de invitación, revocación y borrado del hogar antes de abrir
  pruebas con usuarios reales.

## Controles de implementación y pruebas

- Modelar autorización con pruebas negativas: otra familia, otra alcancía,
  administrador ajeno, rol adulterado y reintentos de la misma solicitud.
- Hacer que cada creación de movimiento admita una clave de idempotencia para
  evitar duplicados cuando la red reintenta una operación.
- Mantener auditoría mínima: actor, acción, recurso, momento y resultado; no
  registrar información sensible innecesaria.
- Revisar las guías locales de `security/cheatsheets/` y `security/asvs/` que
  correspondan antes de añadir autenticación, autorización, sincronización o
  una integración de correo.
