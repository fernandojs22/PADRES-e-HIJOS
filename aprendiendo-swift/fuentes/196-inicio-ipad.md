# Inicio de la adaptación de Cofre de Sueños a iPad

## Cambios solicitados y aplicados

Se inició la adaptación de las pantallas para iPad siguiendo las propuestas guardadas. Se conservaron los recorridos y datos existentes: la interfaz amplia añade navegación lateral y adapta Bienvenida, Alcancías y Metas. Los demás formularios reutilizan las vistas actuales y requieren revisión visual individual antes de dar por concluida la versión iPad.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/project.pbxproj      Configuración para iPhone e iPad
Alcancia/
  HomeView.swift                       Navegación de roles y barra lateral
  WelcomePreviewView.swift             Bienvenida adaptable
  FamilyBankCatalogView.swift          Listado y tarjetas de alcancías
  SavingsGoalsView.swift               Lista adaptable de metas
  Assets.xcassets/                     Icono y recursos gráficos existentes
AlcanciaTests/                         Pruebas del proyecto
```

## Mapa y explicación de los cambios

Las líneas agregadas se muestran en verde; las retiradas, en rojo y tachadas. Los cambios siguen `style-guides/swift.md`: vistas pequeñas, nombres claros y reutilización de componentes; la configuración del proyecto mantiene el mismo target para ambos dispositivos.

### HomeView.swift

Ruta: Alcancia/HomeView.swift · style-guides/swift.md: componentes y responsabilidades claras

Navegación y perfil lateral: se selecciona una raíz y se reutiliza la misma vista funcional. En ancho compacto se conserva la barra inferior.

```diff
@@ -62,6 +62,9 @@
     case piggyBanks
     case goals
-  }
-
+    case profile
+  }
+
+  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
+  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
   let role: AppRole
   var onExit: () -> Void = {}
@@ -81,30 +84,123 @@
 
   var body: some View {
+    Group {
+      if UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular {
+        tabletLayout
+      } else {
+        phoneTabs
+      }
+    }
+    .environment(\.returnToRoleHome, { openTab(.home) })
+    .onChange(of: horizontalSizeClass) { _, size in
+      if size != .regular && selectedTab == .profile { openTab(.home) }
+    }
+    .tint(Palette.ink)
+  }
+
+  private var phoneTabs: some View {
     TabView(selection: Binding(get: { selectedTab }, set: openTab)) {
+      tabRoot { dashboard }
+        .tabItem { Label("Inicio", systemImage: "house") }
+        .tag(Destination.home)
+      if role == .administrator {
+        tabRoot { banks }
+          .tabItem { Label("Alcancías", systemImage: "star") }
+          .tag(Destination.piggyBanks)
+      }
+      tabRoot { goals }
+        .tabItem { Label("Metas", systemImage: "target") }
+        .tag(Destination.goals)
+    }
+  }
+
+  private var tabletLayout: some View {
+    HStack(spacing: 0) {
+      VStack(alignment: .leading, spacing: 12) {
+        HStack(spacing: 10) {
+          Image("WelcomeChestTransparent")
+            .resizable().scaledToFit().frame(width: 40, height: 40)
+            .accessibilityHidden(true)
+          Text(verbatim: "Cofre de Sueños").font(.headline)
+        }
+        .padding(.bottom, 20)
+        sidebarButton("Inicio", systemImage: "house", destination: .home)
+        if role == .administrator {
+          sidebarButton("Alcancías", systemImage: "star", destination: .piggyBanks)
+        }
+        sidebarButton("Metas", systemImage: "target", destination: .goals)
+        Spacer(minLength: 20)
+        Button { openTab(.profile) } label: {
+          HStack(spacing: 12) {
+            Group {
+              if let profilePhotoStorageKey {
+                ProfileAvatar(storageKey: profilePhotoStorageKey,
+                  defaultAsset: role == .administrator ? "Avatar" : "Xavier")
+              } else {
+                Image(role == .administrator ? "Avatar" : "Xavier")
+                  .resizable().scaledToFit()
+              }
+            }
+            .frame(width: 48, height: 48).clipShape(Circle()).accessibilityHidden(true)
+            VStack(alignment: .leading) {
+              Text("Mi perfil").font(.headline)
+              Text(role == .administrator ? "Administrador" : "Miembro")
+                .font(.caption).foregroundStyle(.secondary)
+            }
+            Spacer(minLength: 0)
+          }
+          .padding(8)
+          .background(selectedTab == .profile ? Color.white : Color.clear,
+            in: RoundedRectangle(cornerRadius: 14))
+        }
+        .buttonStyle(.plain)
+      }
+      .padding(20)
+      .frame(width: 230)
+      .frame(maxHeight: .infinity, alignment: .topLeading)
+      .background(Color.purple.opacity(0.08))
       tabRoot {
-        DashboardView(
-          role: role, onExit: onExit, profile: profile, bankCards: bankCards,
-          bankActions: bankActions, administratorName: administratorName, refresh: refresh)
-      }
-      .tabItem { Label("Inicio", systemImage: "house") }
-      .tag(Destination.home)
-
-      if role == .administrator {
-        tabRoot {
-          if let bankCatalog { bankCatalog() }
-          else { PiggyBankListView(showsInvitationExamples: profile == nil) }
-        }
-        .tabItem { Label("Alcancías", systemImage: "star") }
-        .tag(Destination.piggyBanks)
-      }
-
-      tabRoot {
-        SavingsGoalsView(administrator: role == .administrator, refresh: refresh)
-      }
-      .tabItem { Label("Metas", systemImage: "target") }
-      .tag(Destination.goals)
-    }
-    .environment(\.returnToRoleHome, { openTab(.home) })
-    .tint(Palette.ink)
+        switch selectedTab {
+        case .home: dashboard
+        case .piggyBanks: banks
+        case .goals: goals
+        case .profile:
+          if let profile { profile() }
+          else { ProfileExampleView(role: role, onExit: onExit) }
+        }
+      }
+      .frame(maxWidth: .infinity, maxHeight: .infinity)
+    }
+    .foregroundStyle(Palette.ink)
+    .background(Palette.background.ignoresSafeArea())
+  }
+
+  private func sidebarButton(
+    _ title: LocalizedStringKey, systemImage: String, destination: Destination
+  ) -> some View {
+    Button { openTab(destination) } label: {
+      Label(title, systemImage: systemImage)
+        .font(.headline)
+        .frame(maxWidth: .infinity, alignment: .leading)
+        .padding(14)
+        .background(selectedTab == destination ? Color.white : Color.clear,
+          in: RoundedRectangle(cornerRadius: 14))
+    }
+    .buttonStyle(.plain)
+    .accessibilityAddTraits(selectedTab == destination ? .isSelected : [])
+  }
+
+  private var dashboard: some View {
+    DashboardView(
+      role: role, onExit: onExit, profile: profile, bankCards: bankCards,
+      bankActions: bankActions, administratorName: administratorName, refresh: refresh)
+  }
+
+  @ViewBuilder private var banks: some View {
+    if let bankCatalog { bankCatalog() }
+    else { PiggyBankListView(showsInvitationExamples: profile == nil) }
+  }
+
+  private var goals: some View {
+    SavingsGoalsView(administrator: role == .administrator, refresh: refresh)
   }
 
@@ -244,4 +340,5 @@
 
 private struct DashboardView: View {
+  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
   @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
   @Environment(\.savingsGoalWorkspace) private var goalWorkspace
@@ -256,4 +353,8 @@
   let refresh: (() async -> Void)?
 
+  private var usesTabletSidebar: Bool {
+    UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
+  }
+
   private var administratorGreeting: String {
     let hour = Calendar.current.component(.hour, from: .now)
@@ -302,5 +403,5 @@
         }
       }
-      .frame(maxWidth: 600, alignment: .leading)
+      .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular ? 1000 : 600, alignment: .leading)
       .padding(20)
     }
@@ -334,14 +435,16 @@
           .font(.largeTitle.bold())
           .frame(maxWidth: .infinity, alignment: .leading)
-        NavigationLink {
-          profileDestination
-        } label: {
-          Image(systemName: "line.3.horizontal")
-            .font(.title2.weight(.semibold))
-            .frame(width: 56, height: 56)
-            .background(Color.purple.opacity(0.13), in: Circle())
-        }
-        .buttonStyle(.plain)
-        .accessibilityLabel("Abrir Mi perfil")
+        if !usesTabletSidebar {
+          NavigationLink {
+            profileDestination
+          } label: {
+            Image(systemName: "line.3.horizontal")
+              .font(.title2.weight(.semibold))
+              .frame(width: 56, height: 56)
+              .background(Color.purple.opacity(0.13), in: Circle())
+          }
+          .buttonStyle(.plain)
+          .accessibilityLabel("Abrir Mi perfil")
+        }
       }
       SectionTitle(title: "Tus alcancías")
@@ -438,25 +541,27 @@
         }
         .frame(maxWidth: .infinity, alignment: .leading)
-        NavigationLink {
-          profileDestination
-        } label: {
-          Group {
-            if let profilePhotoStorageKey {
-              ProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: "Xavier")
-            } else {
-              Image("Xavier")
-                .resizable()
-                .scaledToFit()
+        if !usesTabletSidebar {
+          NavigationLink {
+            profileDestination
+          } label: {
+            Group {
+              if let profilePhotoStorageKey {
+                ProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: "Xavier")
+              } else {
+                Image("Xavier")
+                  .resizable()
+                  .scaledToFit()
+              }
             }
-          }
-            .frame(width: 56, height: 56)
-            .background(Color.purple.opacity(0.13), in: Circle())
-            .clipShape(Circle())
-            .accessibilityHidden(true)
-        }
-        .buttonStyle(.plain)
-        .accessibilityLabel(memberName.map {
-          AppLanguage.format("Abrir perfil de %@", $0)
-        } ?? AppLanguage.text("Abrir mi perfil"))
+              .frame(width: 56, height: 56)
+              .background(Color.purple.opacity(0.13), in: Circle())
+              .clipShape(Circle())
+              .accessibilityHidden(true)
+          }
+          .buttonStyle(.plain)
+          .accessibilityLabel(memberName.map {
+            AppLanguage.format("Abrir perfil de %@", $0)
+          } ?? AppLanguage.text("Abrir mi perfil"))
+        }
       }
       if workspace?.personalBankAvailable != false {
```

### WelcomePreviewView.swift

Ruta: Alcancia/WelcomePreviewView.swift · style-guides/swift.md: componentes y responsabilidades claras

La bienvenida muestra el panel azul en toda la zona izquierda, con el cofre; la tarjeta de accesos queda a la derecha. Conserva los mismos destinos y traduce el mensaje de iCloud.

```diff
@@ -7,5 +7,12 @@
     var onFamilySelected: (FamilySharingStore.Membership) -> Void = { _ in }
   #endif
+  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
+  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
   private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)
+
+  private var isWideTablet: Bool {
+    UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
+      && !dynamicTypeSize.isAccessibilitySize
+  }
 
   private var footer: String {
@@ -19,61 +26,97 @@
 
   var body: some View {
-    ScrollView {
-      VStack(spacing: 24) {
-        Image("WelcomeChestTransparent")
-          .resizable()
-          .scaledToFit()
-          .frame(width: 200, height: 200)
-          .accessibilityHidden(true)
+    GeometryReader { geometry in
+      ScrollView {
+        if isWideTablet {
+          HStack(spacing: 0) {
+            welcomeIntroduction
+              .frame(maxWidth: .infinity, minHeight: max(600, geometry.size.height))
+              .background {
+                ZStack {
+                  Color(red: 0.86, green: 0.93, blue: 1.0)
+                  Circle()
+                    .fill(Color.blue.opacity(0.07))
+                    .frame(width: 650, height: 650)
+                    .offset(x: -90, y: 190)
+                }
+                .clipped()
+              }
+            VStack(spacing: 24) {
+              Text("¡Bienvenidos!")
+                .font(.largeTitle.bold())
+                .accessibilityAddTraits(.isHeader)
+              welcomeActions
+            }
+            .padding(32)
+            .frame(maxWidth: .infinity)
+            .background(.white, in: RoundedRectangle(cornerRadius: 24))
+            .padding(30)
+            .frame(maxWidth: .infinity)
+          }
+          .frame(maxWidth: .infinity)
+        } else {
+          VStack(spacing: 24) {
+            welcomeIntroduction
+            welcomeActions
+          }
+          .frame(maxWidth: 600)
+          .frame(maxWidth: .infinity, minHeight: max(0, geometry.size.height - 48))
+          .padding(24)
+        }
+      }
+    }
+    .background(Palette.background.ignoresSafeArea())
+    .foregroundStyle(ink)
+    .navigationTitle("Bienvenida")
+    .navigationBarTitleDisplayMode(.inline)
+  }
 
-        VStack(spacing: 10) {
+  private var welcomeIntroduction: some View {
+    VStack(spacing: 24) {
+      Image("WelcomeChestTransparent")
+        .resizable()
+        .scaledToFit()
+        .frame(width: isWideTablet ? 280 : 200, height: isWideTablet ? 280 : 200)
+        .accessibilityHidden(true)
+
+      VStack(spacing: 10) {
+        if isWideTablet {
+          Text(verbatim: "Cofre de Sueños")
+            .font(.largeTitle.bold())
+            .accessibilityAddTraits(.isHeader)
+        } else {
           Text("¡Bienvenidos!")
             .font(.largeTitle.bold())
             .accessibilityAddTraits(.isHeader)
-          Text("Un lugar para aprender a ahorrar en familia.")
-            .font(.title3)
-            .foregroundStyle(.secondary)
-            .multilineTextAlignment(.center)
         }
+        Text("Un lugar para aprender a ahorrar en familia.")
+          .font(.title3)
+          .foregroundStyle(.secondary)
+          .multilineTextAlignment(.center)
+      }
+    }
+  }
 
-        VStack(spacing: 14) {
-          NavigationLink {
-            #if DEBUG || FAMILY_ICLOUD
-              if let sharing {
-                FamilyAccessView(
-                  store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
-              } else {
-                AdministratorWelcomeExampleView()
-              }
-            #else
+  private var welcomeActions: some View {
+    VStack(spacing: 24) {
+      VStack(spacing: 14) {
+        NavigationLink {
+          #if DEBUG || FAMILY_ICLOUD
+            if let sharing {
+              FamilyAccessView(
+                store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
+            } else {
               AdministratorWelcomeExampleView()
-            #endif
-          } label: {
-            Label("Comenzar como administrador", systemImage: "person.badge.key.fill")
-              .font(.headline)
-              .frame(maxWidth: .infinity)
-              .padding(18)
-              .foregroundStyle(.white)
-              .background(ink, in: RoundedRectangle(cornerRadius: 18))
-          }
-
-          NavigationLink {
-            #if DEBUG || FAMILY_ICLOUD
-              if let sharing {
-                FamilyInvitationLookupView(store: sharing)
-              } else {
-                InvitationWelcomeExampleView()
-              }
-            #else
-              InvitationWelcomeExampleView()
-            #endif
-          } label: {
-            Label("Tengo una invitación", systemImage: "envelope.open.fill")
-              .font(.headline)
-              .frame(maxWidth: .infinity)
-              .padding(18)
-              .foregroundStyle(ink)
-              .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
-          }
+            }
+          #else
+            AdministratorWelcomeExampleView()
+          #endif
+        } label: {
+          Label("Comenzar como administrador", systemImage: "person.badge.key.fill")
+            .font(.headline)
+            .frame(maxWidth: .infinity)
+            .padding(18)
+            .foregroundStyle(.white)
+            .background(ink, in: RoundedRectangle(cornerRadius: 18))
         }
 
@@ -81,31 +124,44 @@
           #if DEBUG || FAMILY_ICLOUD
             if let sharing {
-              FamilyAccessView(
-                store: sharing, mode: .recovery, onFamilySelected: onFamilySelected)
+              FamilyInvitationLookupView(store: sharing)
             } else {
-              RestoreAccessExampleView(onFinish: onRecoveryFinished)
+              InvitationWelcomeExampleView()
             }
           #else
-            RestoreAccessExampleView(onFinish: onRecoveryFinished)
+            InvitationWelcomeExampleView()
           #endif
         } label: {
-          Label("¿Ya usaste la app? Recuperar acceso", systemImage: "arrow.clockwise.icloud")
-            .font(.subheadline.weight(.semibold))
-            .multilineTextAlignment(.center)
-            .padding(.vertical, 8)
+          Label("Tengo una invitación", systemImage: "envelope.open.fill")
+            .font(.headline)
+            .frame(maxWidth: .infinity)
+            .padding(18)
+            .foregroundStyle(ink)
+            .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
         }
+      }
 
-        Text(footer)
-          .font(.footnote)
-          .foregroundStyle(.secondary)
+      NavigationLink {
+        #if DEBUG || FAMILY_ICLOUD
+          if let sharing {
+            FamilyAccessView(
+              store: sharing, mode: .recovery, onFamilySelected: onFamilySelected)
+          } else {
+            RestoreAccessExampleView(onFinish: onRecoveryFinished)
+          }
+        #else
+          RestoreAccessExampleView(onFinish: onRecoveryFinished)
+        #endif
+      } label: {
+        Label("¿Ya usaste la app? Recuperar acceso", systemImage: "arrow.clockwise.icloud")
+          .font(.subheadline.weight(.semibold))
           .multilineTextAlignment(.center)
+          .padding(.vertical, 8)
       }
-      .frame(maxWidth: 600)
-      .padding(24)
+
+      Text(verbatim: AppLanguage.text(footer))
+        .font(.footnote)
+        .foregroundStyle(.secondary)
+        .multilineTextAlignment(.center)
     }
-    .background(Color(red: 0.96, green: 0.98, blue: 1.00).ignoresSafeArea())
-    .foregroundStyle(ink)
-    .navigationTitle("Bienvenida")
-    .navigationBarTitleDisplayMode(.inline)
   }
 }
```

### FamilyBankCatalogView.swift

Ruta: Alcancia/FamilyBankCatalogView.swift · style-guides/swift.md: componentes y responsabilidades claras

El catálogo y las tarjetas se adaptan al espacio disponible sin modificar permisos ni sincronización.

```diff
@@ -503,4 +503,11 @@
 
   struct FamilyBankCatalogView: View {
+    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
+    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
+
+    private var isWideTablet: Bool {
+      UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
+        && !dynamicTypeSize.isAccessibilitySize
+    }
     private enum BankFilter: String, CaseIterable {
       case all = "Todas"
@@ -555,6 +562,11 @@
             }
             let filtered = banks.filter { $0.id != ownerID && filter.includes($0) }
-            ForEach(filtered) { bank in
-              bankLink(bank)
+            LazyVGrid(
+              columns: Array(repeating: GridItem(.flexible()), count: isWideTablet ? 2 : 1),
+              spacing: 16
+            ) {
+              ForEach(filtered) { bank in
+                bankLink(bank)
+              }
             }
             if filter != .all && filtered.isEmpty && (filter == .shared || legacyDestination == nil) {
@@ -581,5 +593,5 @@
           }
         }
-        .frame(maxWidth: 600, alignment: .leading)
+        .frame(maxWidth: isWideTablet ? 1000 : 600, alignment: .leading)
         .padding(20)
       }
@@ -624,4 +636,6 @@
 
   struct FamilyBankHomeActions: View {
+    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
+    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
     let catalog: FamilyBankCatalog
     let state: FamilyBankCatalogState
@@ -633,33 +647,38 @@
     var body: some View {
       let canChooseBank = catalog.family.isOwner || state.snapshot.contributionGrant != nil
-      if canChooseBank {
-        let deposits = destinations(for: .deposit)
-        if catalog.family.isOwner || !deposits.isEmpty {
+      let wide = UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
+        && !dynamicTypeSize.isAccessibilitySize
+      let layout = wide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 20))
+      layout {
+        if canChooseBank {
+          let deposits = destinations(for: .deposit)
+          if catalog.family.isOwner || !deposits.isEmpty {
+            NavigationLink {
+              AddMoneyView(destinations: deposits)
+            } label: {
+              MovementActionLabel.deposit
+            }
+            .navigationLinkIndicatorVisibility(.hidden)
+            .disabled(deposits.isEmpty || !canAccess())
+          }
+          let expenses = destinations(for: .expense)
+          if catalog.family.isOwner || !expenses.isEmpty {
+            NavigationLink {
+              RegisterExpenseView(destinations: expenses)
+            } label: {
+              MovementActionLabel.expense
+            }
+            .navigationLinkIndicatorVisibility(.hidden)
+            .disabled(expenses.isEmpty || !canAccess())
+          }
+        } else if legacy.personalBankAvailable
+                    && !state.snapshot.banks.contains(where: { $0.personalOwner != nil }) {
           NavigationLink {
-            AddMoneyView(destinations: deposits)
-          } label: {
-            MovementActionLabel.deposit
-          }
-          .navigationLinkIndicatorVisibility(.hidden)
-          .disabled(deposits.isEmpty || !canAccess())
-        }
-        let expenses = destinations(for: .expense)
-        if catalog.family.isOwner || !expenses.isEmpty {
-          NavigationLink {
-            RegisterExpenseView(destinations: expenses)
+            RegisterExpenseView(member: .xavier)
           } label: {
             MovementActionLabel.expense
           }
           .navigationLinkIndicatorVisibility(.hidden)
-          .disabled(expenses.isEmpty || !canAccess())
-        }
-      } else if legacy.personalBankAvailable
-                  && !state.snapshot.banks.contains(where: { $0.personalOwner != nil }) {
-        NavigationLink {
-          RegisterExpenseView(member: .xavier)
-        } label: {
-          MovementActionLabel.expense
-        }
-        .navigationLinkIndicatorVisibility(.hidden)
+        }
       }
     }
@@ -707,4 +726,11 @@
 
   struct FamilyBankHomeCards: View {
+    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
+    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
+
+    private var isWideTablet: Bool {
+      UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
+        && !dynamicTypeSize.isAccessibilitySize
+    }
     let catalog: FamilyBankCatalog
     let state: FamilyBankCatalogState
@@ -750,10 +776,10 @@
                   }
                   .buttonStyle(.plain)
-                  .containerRelativeFrame(.horizontal) { width, _ in width * 0.588 }
+                  .containerRelativeFrame(.horizontal) { width, _ in width * (isWideTablet ? 0.25 : 0.588) }
                   .id("inviteMemberCard")
                 }
                 ForEach(ordered) { bank in
                   bankLink(bank)
-                    .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
+                    .containerRelativeFrame(.horizontal) { width, _ in width * (isWideTablet ? 0.34 : 0.84) }
                 }
               }
```

### SavingsGoalsView.swift

Ruta: Alcancia/SavingsGoalsView.swift · style-guides/swift.md: componentes y responsabilidades claras

Las metas usan dos columnas en iPad amplio y vuelven a una columna con texto de accesibilidad.

```diff
@@ -3,4 +3,5 @@
 struct SavingsGoalsView: View {
   @Environment(\.dynamicTypeSize) private var dynamicTypeSize
+  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
   @Environment(\.savingsGoalWorkspace) private var workspace
   var administrator = false
@@ -8,4 +9,9 @@
   @State private var selectedBank: String?
   private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)
+
+  private var isWideTablet: Bool {
+    UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
+      && !dynamicTypeSize.isAccessibilitySize
+  }
 
   private var banks: [MovementWorkspace.BankOption] { workspace?.availableBanks() ?? [] }
@@ -107,5 +113,5 @@
           .foregroundStyle(.secondary)
       }
-      .frame(maxWidth: 600, alignment: .leading)
+      .frame(maxWidth: isWideTablet ? 1000 : 600, alignment: .leading)
       .padding(20)
     }
@@ -135,30 +141,35 @@
         .background(.white, in: RoundedRectangle(cornerRadius: 20))
     }
-    ForEach(goals) { goal in
-      VStack(alignment: .leading, spacing: 12) {
-        SavingsGoalSummary(goal: goal)
-        if (administrator && selectedBank == nil) || (!administrator && goal.shared) {
-          Label(goal.bankName, systemImage: goal.shared ? "person.2.fill" : "tag")
-            .font(.subheadline)
-            .foregroundStyle(.secondary)
-        }
-        NavigationLink {
-          GoalDetailExampleView(goal: goal, editable: administrator || !goal.shared)
-        } label: {
-          Label(administrator || goal.shared ? "Ver la meta" : "Ver mi meta", systemImage: "info.circle")
-            .font(.headline)
-        }
-        if !goal.completed {
+    LazyVGrid(
+      columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: isWideTablet ? 2 : 1),
+      spacing: 16
+    ) {
+      ForEach(goals) { goal in
+        VStack(alignment: .leading, spacing: 12) {
+          SavingsGoalSummary(goal: goal)
+          if (administrator && selectedBank == nil) || (!administrator && goal.shared) {
+            Label(goal.bankName, systemImage: goal.shared ? "person.2.fill" : "tag")
+              .font(.subheadline)
+              .foregroundStyle(.secondary)
+          }
           NavigationLink {
-            WeeklySavingsExampleView(goal: goal)
+            GoalDetailExampleView(goal: goal, editable: administrator || !goal.shared)
           } label: {
-            Label("Ver cuánto ahorrar", systemImage: "calendar")
+            Label(administrator || goal.shared ? "Ver la meta" : "Ver mi meta", systemImage: "info.circle")
               .font(.headline)
           }
-        }
-      }
-      .padding(18)
-      .frame(maxWidth: .infinity, alignment: .leading)
-      .background(.white, in: RoundedRectangle(cornerRadius: 20))
+          if !goal.completed {
+            NavigationLink {
+              WeeklySavingsExampleView(goal: goal)
+            } label: {
+              Label("Ver cuánto ahorrar", systemImage: "calendar")
+                .font(.headline)
+            }
+          }
+        }
+        .padding(18)
+        .frame(maxWidth: .infinity, alignment: .leading)
+        .background(.white, in: RoundedRectangle(cornerRadius: 20))
+      }
     }
   }
```

### project.pbxproj

Ruta: Alcancia.xcodeproj/project.pbxproj · style-guides/swift.md: componentes y responsabilidades claras

Xcode compila para iPhone y iPad; el siguiente número de compilación es 11.

```diff
@@ -325,5 +325,5 @@
 				CODE_SIGN_ENTITLEMENTS = Alcancia/Alcancia.entitlements;
 				CODE_SIGN_STYLE = Automatic;
-				CURRENT_PROJECT_VERSION = 10;
+				CURRENT_PROJECT_VERSION = 11;
 				DEVELOPMENT_TEAM = Z22XSK9R47;
 				GENERATE_INFOPLIST_FILE = YES;
@@ -337,5 +337,5 @@
 				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
 				SWIFT_VERSION = 5.0;
-				TARGETED_DEVICE_FAMILY = 1;
+				TARGETED_DEVICE_FAMILY = "1,2";
 			};
 			name = Debug;
@@ -349,5 +349,5 @@
 				CODE_SIGN_ENTITLEMENTS = Alcancia/Alcancia.entitlements;
 				CODE_SIGN_STYLE = Automatic;
-				CURRENT_PROJECT_VERSION = 10;
+				CURRENT_PROJECT_VERSION = 11;
 				DEVELOPMENT_TEAM = Z22XSK9R47;
 				GENERATE_INFOPLIST_FILE = YES;
@@ -361,5 +361,5 @@
 				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "FAMILY_ICLOUD $(inherited)";
 				SWIFT_VERSION = 5.0;
-				TARGETED_DEVICE_FAMILY = 1;
+				TARGETED_DEVICE_FAMILY = "1,2";
 			};
 			name = Release;
@@ -375,5 +375,5 @@
 				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "$(inherited) XCODE_TESTS";
 				SWIFT_VERSION = 5.0;
-				TARGETED_DEVICE_FAMILY = 1;
+				TARGETED_DEVICE_FAMILY = "1,2";
 				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/Alcancia.app/Alcancia";
 			};
@@ -390,5 +390,5 @@
 				SWIFT_ACTIVE_COMPILATION_CONDITIONS = "$(inherited) XCODE_TESTS";
 				SWIFT_VERSION = 5.0;
-				TARGETED_DEVICE_FAMILY = 1;
+				TARGETED_DEVICE_FAMILY = "1,2";
 				TEST_HOST = "$(BUILT_PRODUCTS_DIR)/Alcancia.app/Alcancia";
 			};
```

## Comprobación y trabajo pendiente

Debug y Release compilaron para el simulador. Se observó la bienvenida en el iPad simulado y se ajustó su composición; queda verificar visualmente la versión ajustada, las demás pantallas y las pruebas automatizadas. Antes de publicar, comprobar horizontal, vertical y multitarea; recorrer formularios, perfiles, historial, invitaciones y accesibilidad con datos y cuentas autorizadas. No se modificaron las reglas de CloudKit en esta etapa.
