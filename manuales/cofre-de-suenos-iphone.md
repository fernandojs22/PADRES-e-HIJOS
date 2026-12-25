# Cofre de Sueños en iPhone

Guía familiar de la Fase 1. Usa las instrucciones de cada rol para empezar,
registrar movimientos y ahorrar para una meta. Los importes son ficticios.
Las capturas proceden de pruebas anteriores de la app. Pueden mostrar nombres
de ejemplo y pequeñas diferencias con la beta actual.

## 1. Entra a tu familia

En TestFlight, acepta el correo de Apple y abre Cofre de Sueños en tu iPhone.
Para iniciar una familia nueva, toca **Comenzar como administrador**. Elige
el nombre familiar, tu apodo y un avatar. Puedes añadir la fecha de nacimiento
si lo deseas. Al terminar, entrarás a **Inicio**.

Si te invitaron, abre el enlace enviado por tu familia o usa **Tengo una
invitación** para escribir el código compatible o pegar el enlace. Confirma
**Unirme a la familia**. Si ya aceptaste antes, usa **Recuperar acceso**
con la misma cuenta de iCloud y elige la familia si aparece más de una.

![Bienvenida con el cofre en una prueba anterior.](../design/mockups/fase-1/bienvenida-cofre-transparente.png)

## 2. Inicio del administrador

En **Inicio** puedes ver saldos y actividad reciente. Desliza las tarjetas
para ver más alcancías o toca una para abrir su detalle.
En la parte inferior están **Inicio**, **Alcancías** y **Metas**.
El menú de tres líneas arriba abre **Mi perfil** en la versión actual.

![Inicio del administrador en una captura de pruebas.](../design/mockups/fase-1/111-admin-inicio.png)

## 3. Alcancías, miembros e invitaciones

En **Alcancías**, tu alcancía aparece primero. El filtro permite consultar
alcancías de miembros o compartidas. Toca **Agregar alcancía** para crear
una propia o compartida. En el detalle de una compartida, el administrador
puede elegir qué miembros la consultan y cambiar su foto. La alcancía
personal de un miembro se vincula al confirmarse su membresía.

En **Alcancías > Ver invitaciones**, toca **Invitar a una persona** y
escribe el correo de su Cuenta de Apple. Prepara el enlace y envíalo.
En esa misma lista puedes consultar el estado o cancelar una invitación
pendiente. Para retirar a un miembro confirmado, usa su alcancía o
la administración familiar.

![Formulario de correo de una invitación privada en el simulador.](../design/mockups/fase-1/invitacion-solo-correo-simulador.png)

## 4. Poner dinero y anotar gastos

En **Inicio**, el administrador puede tocar **Poner dinero** o **Anotar
un gasto**. Elige la alcancía y escribe el importe. Revisa el concepto y
la fecha, toca **Completar** y confirma el resumen. Si el depósito
corresponde a la mesada semanal y coincide con su día, la app puede
sugerir el importe. Cada alcancía admite su propia configuración de mesada.
Los miembros pueden anotar gastos en su alcancía. Con permiso de
**Cotitular**, también pueden poner dinero en su alcancía y registrar
movimientos en las compartidas autorizadas.

![Formulario real de depósito, capturado durante las pruebas de diseño.](../design/mockups/fase-1/agregar-dinero-real-final.png)

## 5. Historial y correcciones

Desde **Inicio**, abre los movimientos. Desde una alcancía, **Ver historial
completo** abre el historial filtrado para esa alcancía. Toca una fila
para ver el concepto, fecha e importe. El administrador puede filtrar el
historial familiar y editar o anular los movimientos autorizados. Editar el
concepto o la fecha conserva el importe. Una anulación conserva el registro
original y crea una corrección.

![Filtros del historial familiar en una captura de pruebas.](../design/mockups/fase-1/historial-filtros-real.png)

## 6. Inicio del miembro

La tarjeta verde muestra tu dinero disponible. Toca **Anotar un gasto** y
completa importe, concepto y fecha. Puedes consultar las alcancías compartidas
a las que te dieron acceso y ver sus movimientos. Toca tu avatar para abrir
**Mi perfil**. El icono de diana abre **Metas**.

![Inicio del miembro en una captura de pruebas.](../design/mockups/fase-1/110-inicio-miembro-diseno-restaurado.png)

## 7. Crear, revisar y completar metas

Abre **Metas > Crear una meta**. Escribe qué quieres lograr, cuánto cuesta
y, si quieres, elige una fecha. La mesada y el saldo disponible pueden
sugerir una fecha que puedes cambiar. En la tarjeta de la meta, toca
**Ver la meta** o **Ver cuánto ahorrar**. Las metas activas permiten
consultar el progreso. Al completar una meta con saldo suficiente, se
registra un gasto por su importe. En las compartidas, el miembro consulta
las metas autorizadas. El administrador puede gestionar las de su familia.

![Vista del ahorro semanal durante las pruebas.](../design/mockups/fase-1/plan-semanal-real.png)

## 8. Perfil, avisos y permisos

Desde **Mi perfil**, puedes tocar la foto para elegir una imagen
y usar **Aplicar cambios** para los datos del perfil. El administrador
gestiona **Cotitular** y el PIN en **Administrar familia > Miembros y
alcancías**. También puede personalizar los conceptos de depósito o
configurar los avisos de la familia. El miembro puede abrir la
configuración de notificaciones de iOS. **Cerrar sesión** vuelve a
Bienvenida. Si hay un PIN activo para el miembro, se solicita al salir.

![Foto de perfil del miembro y acceso a la fototeca durante las pruebas.](../design/mockups/fase-1/106-fototeca-perfil-miembro.png)

## 9. Usar la app sin internet

Puedes consultar la última copia guardada. Los movimientos admitidos sin
conexión quedan pendientes hasta confirmarse y muestran un reloj pequeño.
Al volver a tener conexión, la app reintenta. Desliza hacia abajo o abre
**Mi perfil > Sincronización > Comprobar ahora** para consultar o enviar
cambios. Espera a que se quite el reloj y revisa que el movimiento aparezca
una sola vez. Para ver banners, comprueba que iOS permite notificaciones.

![Ejemplo de un gasto pendiente de confirmación en la app en ejecución.](../design/mockups/fase-1/101-gasto-pendiente-de-confirmacion.png)
