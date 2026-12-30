# Retirar la demostración

## Cambios solicitados y aplicados

Se retiró el acceso a la demostración en el perfil de familia y sus pantallas exclusivas. La bienvenida, la recuperación, las invitaciones reales y los componentes utilizados por la aplicación siguen disponibles. Algunos tipos y datos de ejemplo permanecen como apoyo de componentes compartidos y requieren una revisión separada antes de eliminarlos.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                 Configuración de compilación y pruebas
Alcancia/FamilyAccessView.swift     Gestión de la familia confirmada
Alcancia/WelcomePreviewView.swift  Bienvenida y navegación real de iCloud
Alcancia/InvitationStatusView.swift Estado de invitaciones reales
Alcancia/HomeView.swift             Pestañas y componentes compartidos
Alcancia/HomeDashboardView.swift    Inicio de ambos roles
AlcanciaTests/                     Pruebas automatizadas
```

## Mapa de archivos y cambios

### Perfil familiar

Ruta: Alcancia/FamilyAccessView.swift · style-guides/swift.md: vistas y estado local claros

Se retiraron el estado, el botón y la presentación de la demostración. No cambia el cierre de familia.

```diff
- @State private var showingDemo = false
- Button { showingDemo = true } label: {
-   DreamButtonLabel("Ver demostración", tone: .white)
- }
- .sheet(isPresented: $showingDemo) {
-   RoleSelectionView(onClose: { showingDemo = false })
- }
```

### Bienvenida

Ruta: Alcancia/WelcomePreviewView.swift · style-guides/swift.md: dependencias explícitas

La bienvenida recibe el almacén de iCloud y conduce directamente a las rutas reales de administrador, invitación y recuperación. Ya no selecciona pantallas ficticias cuando falta el almacén.

```diff
- var sharing: FamilySharingStore?
+ let sharing: FamilySharingStore
- AdministratorWelcomeExampleView()
- InvitationWelcomeExampleView()
- RestoreAccessExampleView(onFinish: onRecoveryFinished)
```

### Invitaciones y alcancías

Ruta: Alcancia/InvitationStatusView.swift y Alcancia/HomeView.swift · style-guides/swift.md: evitar rutas duplicadas

Se quitó la lista de invitaciones simuladas y la lista de alcancías de demostración. Se conservan la lista real y los componentes compartidos. La ruta alternativa sin catálogo presenta un estado vacío.

```diff
- InvitationList(isExample: false) {
+ InvitationList() {
- else { PiggyBankListView(showsInvitationExamples: profile == nil) }
+ else { DreamNote(text: "Aún no hay alcancías vinculadas.") }
```

### Archivos exclusivos retirados

Ruta: Alcancia/ · style-guides/swift.md: eliminar código sin uso

Se eliminaron RoleSelectionView, AdministratorWelcomeExampleView, InvitationWelcomeExampleView, WelcomeSuccessExampleView, RestoreAccessExampleView, RestoreSuccessExampleView, InviteMemberView, ReviewMovementView y SyncStatusExampleView. No se eliminaron los formularios reales ni las reglas de CloudKit.

### Inicio

Ruta: Alcancia/HomeDashboardView.swift · style-guides/swift.md: evitar rutas obsoletas

Se retiró el enlace al ejemplo de sincronización y el rótulo de datos de ejemplo. Inicio conserva la versión del paquete.

```diff
- NavigationLink { SyncStatusExampleView() }
- Text(verbatim: workspace == nil ? AppLanguage.text("Datos de ejemplo") : buildVersion)
+ Text(verbatim: buildVersion)
```

## Verificación y límites

Debug y Release compilaron correctamente. La suite de Xcode completó 33 pruebas y el paquete de autorización 13, sin fallos. La primera ejecución del simulador sin firma no inició; se repitió con firma de desarrollo y pasó. La validación entre cuentas de iCloud y la revisión visual en dispositivos se realizan por separado; no se enviaron cambios a TestFlight en esta tarea.
