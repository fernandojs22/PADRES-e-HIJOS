# Cambios

## Sin publicar

- La edición de depósitos usa la misma lista de conceptos que «Agregar dinero»;
  los gastos mantienen una descripción libre.
- El detalle de movimientos ofrece opciones demostrativas para editar y
  eliminar, explicando la corrección sin alterar el historial original.
- Añadido el detalle demostrativo de movimientos y una explicación visual de
  la corrección compensatoria, sin guardar cambios ni modificar saldos.
- El historial de ejemplo permite combinar filtros por integrante, movimiento
  y período, y muestra un estado cuando no hay resultados.
- Añadida la pantalla demostrativa de historial familiar, con movimientos
  identificados por integrante y agrupados por fecha.
- Añadida la pantalla de detalle de ejemplo para las alcancías de Xavier y
  Josefina, con saldo, meta y movimientos ilustrativos.
- Añadida una lista demostrativa de invitaciones pendientes, aceptadas y
  canceladas, accesible desde la pestaña «Alcancías».
- Añadida la pantalla de ejemplo para invitar a una persona, sin enviar
  invitaciones ni vincular dispositivos.
- Reducido un 40 % el tamaño visual de los símbolos de las tarjetas de alcancías.
- Las tarjetas de ejemplo del administrador muestran un símbolo en la esquina
  superior derecha, independiente del avatar del integrante.
- La creación demostrativa permite indicar saldo inicial y elegir pesos
  dominicanos o dólares estadounidenses; los importes ya no muestran «RD$».
- Añadido el formulario demostrativo para crear una alcancía propia, con
  nombre, símbolo y saldo inicial ilustrativo; no guarda datos.
- El menú para agregar una alcancía aparece junto a su botón, con iconos para
  distinguir la creación propia de la invitación.
- La pestaña «Alcancías» muestra las alcancías de ejemplo y ofrece accesos
  demostrativos para crear una propia o invitar a otra persona.
- Los formularios de depósito y gasto incluyen iconos y muestran sus detalles
  en un mensaje emergente, sin salir de la pantalla ni guardar movimientos.
- Añadida una revisión demostrativa de depósitos y gastos antes de confirmar;
  no guarda movimientos ni modifica saldos.
- Añadido el formulario demostrativo de gastos para el administrador, sin
  guardar movimientos ni modificar saldos.
- El formulario de depósito acepta solo dígitos y ofrece conceptos de ejemplo,
  con «Mesada semanal» seleccionado inicialmente.
- Añadida la pantalla demostrativa para agregar dinero con alcancía, importe,
  concepto y fecha; todavía no registra depósitos ni modifica saldos.
- Las alcancías del administrador se presentan en una lista horizontal
  desplazable, con una parte de la siguiente tarjeta visible.
- Añadido el acceso de demostración «Registrar gasto» al panel del administrador.
- Retirado el avatar de la selección de roles y añadido el nombre de la
  alcancía a los movimientos de ejemplo del administrador.
- Añadidos el avatar de Xavier a su pantalla y una alcancía de ejemplo para
  Josefina; el acceso al historial ahora usa un título general.
- Integrado el icono del cofre elegido para la aplicación de iPhone.
- Ajustado el formato Swift al límite de 100 columnas y a las reglas de saltos
  de línea y sentencias de la guía de estilo, sin cambios funcionales previstos.
- Añadido el avatar ilustrado del administrador a las pantallas de bienvenida
  y administración mediante un componente compartido de SwiftUI.
- Añadido el conjunto de imágenes `Xavier` para que la vista encuentre el
  avatar seleccionado; se conservó el conjunto anterior `Avatar`.
- Vistas iniciales para ambos roles inspiradas en los mockups, con ilustraciones
  y datos de ejemplo; las acciones aún no guardan datos.
- Primera estructura SwiftUI, selección de vista y navegación base para los
  roles de administrador y miembro, con estados vacíos de demostración.
- Proyecto corregido y compilado para el simulador de iPhone; primera apertura
  verificada en el simulador. La aplicación aún no sincroniza ni guarda datos.
- Documentados los pasos para ejecutar la app en simulador y en iPhone, la firma
  de desarrollo, la confianza del desarrollador y la advertencia de Xcode sobre
  las rutas de cabeceras.
