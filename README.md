# Prestando

Aplicación móvil Flutter para la gestión de préstamos de pequeños prestamistas y emprendedores informales, principalmente en República Dominicana. Permite administrar clientes, préstamos, pagos, recibos y respaldos desde el propio dispositivo, con almacenamiento local en SQLite.

- **Paquete Android:** `com.yerytech.prestando`
- **Versión:** `1.0.0+1`
- **Estado:** aplicación en desarrollo, con funcionalidades operativas y otras parcialmente implementadas.

> Este README describe el código que existe actualmente en el repositorio. No es un roadmap ni una certificación de compilación o de pruebas.

---

## 1. Descripción

Prestando centraliza la operación diaria de un prestamista informal:

- Registro de clientes.
- Creación de préstamos con capital, tasa de interés, modalidad semanal o mensual y mora opcional.
- Registro de pagos con desglose de mora, interés y capital.
- Generación de recibos con código QR y PDF.
- Consulta de métricas generales del negocio.
- Calendario de pagos registrados.
- Configuración de los datos del negocio y del comportamiento de la aplicación.
- Respaldos locales y respaldos en Google Drive.

La aplicación está pensada para funcionar sin un servidor propio: la base de datos vive en el dispositivo y la conexión a Internet solo es necesaria para las funciones de Google Drive.

---

## 2. Problema que busca resolver y público objetivo

Muchos prestamistas pequeños administran sus préstamos en cuadernos, hojas de cálculo o mensajes de texto. Eso dificulta:

- Saber cuánto capital e interés tiene pendiente cada cliente.
- Registrar pagos parciales y calcular mora.
- Emitir un comprobante de pago.
- Consultar rápidamente el estado de un préstamo.
- Conservar una copia de seguridad de la información.

Prestando busca resolver esos problemas con una aplicación móvil sencilla, en español y con pesos dominicanos (RD$) como moneda de referencia.

**Público objetivo:** prestamistas individuales, pequeños negocios de préstamos, microfinancieras informales y emprendedores que otorgan crédito a clientes de su comunidad.

---

## 3. Tecnologías utilizadas y versiones relevantes

| Área | Tecnología | Versión o restricción |
|---|---|---|
| Framework | Flutter | Resolución actual del lock: `>=3.47.0` |
| Lenguaje | Dart | `pubspec.yaml`: `^3.12.2`; lock: `>=3.13.0 <4.0.0` |
| Estado | `flutter_riverpod` | `2.6.1` |
| Base de datos | `sqflite` | `2.4.4+2` |
| Rutas de archivos | `path` / `path_provider` | `1.9.1` / `2.1.6` |
| Google | `google_sign_in` | `6.3.0` |
| Google APIs | `googleapis` | `13.2.0` |
| PDF | `pdf` | `3.13.1` |
| Impresión | `printing` | `5.15.1` |
| Compartir archivos | `share_plus` | `10.1.4` |
| Códigos QR | `qr_flutter` | `4.1.0` |
| Calendario | `table_calendar` | `3.2.1` |
| Imágenes | `image_picker` | `1.2.4` |
| Formatos | `intl` | `0.20.3` |
| HTTP | `http` | `1.6.0` |
| Utilidades | `crypto`, `uuid`, `dartz`, `equatable` | `3.0.7`, `4.6.0`, `0.10.1`, `2.1.0` |

El proyecto declara además varias dependencias que no participan en el flujo principal de la interfaz actual:

- `flutter_blue_plus`, `flutter_local_notifications` y `timezone`: no se usan para imprimir por Bluetooth ni para programar notificaciones.
- `fl_chart`, `shimmer`, `cached_network_image` y `flutter_animate`: no se usan en las pantallas actuales.
- `connectivity_plus`, `archive` y `open_file`: declaradas, sin uso efectivo en la interfaz.
- `url_launcher`: solo aparece en un método de compartir por WhatsApp que las pantallas no invocan.
- `googleapis`: se usa en una implementación secundaria de Google Drive; el flujo principal de la pantalla de respaldos usa `http` directamente.

`build_runner` y `riverpod_generator` están declarados como dependencias de desarrollo, pero el código no contiene archivos generados ni anotaciones `@riverpod`; no se requiere ejecutar generación de código para compilar.

---

## 4. Funcionalidades realmente implementadas

### 4.1 Gestión de clientes

- Listado de clientes ordenado por nombre.
- Búsqueda por nombre, apellido, cédula o teléfono, con retardo de 300 ms.
- Creación de clientes con nombre, apellido, cédula, teléfono, dirección y nota.
- Validación de campos y de cédula duplicada.
- Edición de clientes existentes.
- Eliminación de clientes desde el listado, con confirmación.
- Vista de detalle del cliente con resumen de préstamos y accesos a sus préstamos.

### 4.2 Gestión de préstamos

- Creación de préstamos asociados a un cliente.
- Campos: capital, tasa de interés, fecha del préstamo, modalidad semanal o mensual, interés acumulativo, mora opcional y notas.
- Cálculo de interés simple: `capital × (tasa / 100)`.
- Cálculo de total, saldo, capital pendiente e interés pendiente.
- El modelo admite los estados activo, pagado, vencido, moroso y cancelado; la creación de préstamos usa el estado activo y los pagos lo cambian a pagado cuando corresponde.
- Cálculo de mora sobre el capital pendiente, con tasa y días de gracia configurables.
- Vista de detalle con resumen, progreso de pago, próximo pago y listado de pagos.
- Registro de pagos desde el detalle del préstamo.

No existe una pantalla de edición ni de eliminación de préstamos. El repositorio y el datasource sí exponen `updateLoan` y `deleteLoan`, pero la interfaz no los utiliza.

### 4.3 Registro de pagos

- Registro de pagos con monto, fecha, método de pago y notas.
- Métodos disponibles: efectivo, transferencia u otro.
- Validación para impedir pagos superiores al saldo pendiente más la mora.
- Distribución automática del pago en este orden: mora, interés y capital.
- Actualización del capital pagado, interés pagado, estado del préstamo y próximo pago.
- Visualización previa del desglose antes de guardar.
- Generación automática de un recibo al registrar el pago.

Los pagos no se pueden editar ni eliminar desde la interfaz. `deletePayment` existe en el repositorio, pero no está expuesto en las pantallas.

### 4.4 Recibos

- Generación de un recibo por pago con número de recibo, datos del negocio, datos del cliente, desglose de mora/interés/capital, saldo anterior, saldo actual y fecha.
- Almacenamiento de los recibos en SQLite.
- Listado de recibos.
- Vista de detalle del recibo.
- Código QR generado a partir de los datos del recibo.
- Generación de PDF.
- Compartir el PDF mediante el diálogo del sistema.
- Impresión mediante el diálogo de impresión del sistema (`Printing.layoutPdf`).

La impresión no se realiza por Bluetooth directo ni por un protocolo térmico propio: se delega en el diálogo de impresión del sistema operativo, usando un formato de página tipo rollo de 58 mm u 80 mm.

### 4.5 Dashboard

- Total prestado.
- Total recuperado.
- Cantidad de clientes activos.
- Cantidad de préstamos activos.
- Cobros del día, de la semana y del mes.
- Capital pendiente.
- Intereses pendientes.
- Navegación inferior a clientes, recibos, calendario y ajustes.

El provider del dashboard también calcula el interés pagado y la cantidad de préstamos vencidos, pero la pantalla no muestra esas dos métricas. El dashboard usa tarjetas de métricas. No incluye gráficas: `fl_chart` está declarado, pero no se utiliza.

### 4.6 Calendario

- Vista mensual, semanal y diaria mediante `table_calendar`.
- Carga de los pagos registrados por fecha.
- Detalle de los pagos de un día seleccionado.

El calendario muestra **pagos ya registrados**, no cuotas programadas, vencimientos ni fechas futuras de cobro. No existe un modelo de cuotas o calendario de amortización.

### 4.7 Configuración del negocio y preferencias

- Nombre del negocio.
- Logo del negocio, seleccionado desde la galería y almacenado en el dispositivo.
- Dirección, teléfono, correo y RNC.
- Interés acumulativo por defecto.
- Tipo de préstamo por defecto: semanal o mensual.
- Tamaño de impresión: 58 mm, 80 mm o A4/Carta.
- Interruptor de modo oscuro.
- Interruptor de notificaciones.
- Configuración de mora: activar, tasa y días de gracia.
- Inicio y cierre de sesión con Google.
- Pantalla "Acerca de".

El modo oscuro cambia el tema durante la sesión, pero no se carga desde la base de datos al iniciar la aplicación ni se guarda como parte del formulario de configuración. El valor `dark_mode` existe en la tabla `business_settings`, pero no se usa para restaurar el tema al arrancar.

El interruptor de notificaciones solo guarda una preferencia. No programa ni entrega notificaciones locales.

### 4.8 Respaldos

- Creación de un respaldo local copiando el archivo `prestando.db` al directorio de documentos de la aplicación, dentro de `backups/`.
- Cálculo de hash SHA-256 del archivo respaldado.
- Registro del respaldo en la tabla `backup_history`.
- Historial de respaldos en la pantalla de respaldos.
- Exportación de datos a JSON.
- Subida del JSON a Google Drive.
- Descarga y restauración desde Google Drive.
- Configuración de respaldo automático (interruptor e intervalo), almacenada en `business_settings`.

Limitaciones importantes de los respaldos:

- La restauración desde un archivo local no está implementada: la pantalla muestra "Funcionalidad de seleccion de archivo proximamente".
- El respaldo automático no tiene un programador que lo ejecute; solo se guarda la preferencia.
- La copia directa de `prestando.db` puede omitir transacciones recientes porque la base de datos usa WAL (`prestando.db-wal`). No se copian los archivos auxiliares.
- La restauración desde Google Drive tiene un problema de anidamiento: el JSON exportado se envuelve dentro de otro objeto `data` y luego se intenta importar esperando una sola capa. El resultado puede ser la eliminación de las tablas actuales sin importar los registros.
- Los respaldos no están cifrados.
- Existen dos implementaciones de Google Drive con alcances distintos (`drive.file` y `drive.appdata`). El flujo principal de la pantalla usa `drive.appdata`; la implementación con `drive.file` queda como código secundario.

### 4.9 Navegación

- `Navigator 1.0` con rutas nombradas mediante `AppRouter.onGenerateRoute`.
- Pantalla de inicio (splash) que redirige al dashboard después de dos segundos.
- Rutas para dashboard, clientes, formularios, detalle de cliente, selección de cliente, préstamos, pagos, recibos, calendario, respaldos y ajustes.

No se usa `go_router` ni un sistema declarativo de rutas.

---

## 5. Funcionalidades parciales y sus limitaciones

| Funcionalidad | Lo que existe | Limitación |
|---|---|---|
| Edición de préstamos | `updateLoan` en repositorio y datasource | No hay acción de edición en la interfaz |
| Eliminación de préstamos | `deleteLoan` en repositorio y datasource | No hay acción de eliminación en la interfaz |
| Eliminación de pagos | `deletePayment` en repositorio | No hay acción de eliminación en la interfaz |
| Calendario | Pagos registrados por día | No muestra cuotas, vencimientos ni pagos futuros |
| Impresión térmica | PDF en formato rollo y diálogo del sistema | No hay conexión Bluetooth ni comando ESC/POS |
| Notificaciones | Preferencia, tabla `notifications` y dependencia declarada | No se programan ni se muestran notificaciones |
| Tema oscuro | Interruptor y `themeModeProvider` | No se persiste ni se restaura al iniciar |
| Respaldo automático | Preferencia e intervalo en la base de datos | No hay tarea programada que lo ejecute |
| Restauración local | `restoreBackup` en el repositorio | La pantalla no permite seleccionar el archivo |
| Respaldo en Drive | Subida y descarga de JSON | Dos implementaciones incompatibles en alcance y posible fallo al restaurar |
| Autenticación | Inicio de sesión con Google para Drive | No protege el acceso a la aplicación |
| Reportes | Datos y PDF de recibos | No existe generación de reportes |

---

## 6. Funcionalidades pendientes

- Edición y eliminación de préstamos desde la interfaz.
- Edición y eliminación de pagos desde la interfaz.
- Modelo de cuotas, amortización y fechas de vencimiento.
- Calendario de cuotas programadas y recordatorios de pago.
- Entrega real de notificaciones locales.
- Reportes de cartera, cobros, mora y clientes.
- Restauración local mediante selector de archivos.
- Respaldo automático programado.
- Cifrado de la base de datos y de los respaldos.
- Autenticación como puerta de entrada a la aplicación.
- Sincronización o backend remoto.
- Pruebas automatizadas de la aplicación.

---

## 7. Arquitectura actual del proyecto

Prestando sigue una **arquitectura por capas inspirada en Clean Architecture**, no una implementación estricta de Clean Architecture. Existen entidades, contratos de repositorio y casos de uso, pero algunas capas conocen detalles de otras y no se respeta siempre la inversión de dependencias.

### 7.1 `core`

Contiene elementos transversales:

- Constantes de aplicación, base de datos y API.
- Errores y fallos (`exceptions`, `failures`).
- Tema claro y oscuro.
- Utilidades de fechas, números, validaciones y QR.
- Servicios de PDF, compartir archivos, generación de recibos e impresión.

Algunos de estos servicios dependen directamente de paquetes externos y de entidades de dominio, por lo que `core` no es completamente independiente.

### 7.2 `domain`

Define el modelo de negocio y los contratos:

- Entidades: `Client`, `Loan`, `Payment`, `Receipt`, `Backup`.
- Contratos de repositorio: clientes, préstamos, pagos, respaldos, negocio y autenticación.
- Casos de uso para clientes, préstamos, pagos y respaldos.

La entidad `Loan` contiene cálculos de interés, saldo y mora. Algunos casos de uso y providers instancian implementaciones concretas de `data`, lo que rompe la separación ideal entre dominio e infraestructura.

### 7.3 `data`

Implementa el acceso a datos y los servicios externos:

- `database/`: apertura de SQLite, creación del esquema y migraciones.
- `datasources/local/`: operaciones SQL de clientes, préstamos y pagos.
- `datasources/remote/`: autenticación con Google y acceso a Google Drive.
- `models/`: mapeo entre filas SQLite y entidades; algunos modelos contienen consultas SQL.
- `repositories/`: implementaciones de los contratos de dominio.
- `services/`: respaldo en la nube, configuración de nube y perfil.

Los modelos extienden entidades de dominio y concentran lógica de persistencia. Esto simplifica el código, pero mezcla responsabilidades.

### 7.4 `presentation`

Contiene la interfaz y el estado de la aplicación:

- `screens/`: pantallas de dashboard, clientes, préstamos, pagos, recibos, calendario, respaldos, ajustes y splash.
- `widgets/`: componentes reutilizables.
- `providers/`: estado con Riverpod.
- `router/`: rutas nombradas y `RouteObserver`.

El estado usa una mezcla de `ChangeNotifierProvider`, `StateProvider` y `NotifierProvider`. Varios providers crean directamente repositorios y datasources concretos, por lo que la inyección de dependencias no es uniforme.

### 7.5 Flujo general

```
presentation (pantallas/providers)
        ↓
domain (entidades, casos de uso, contratos)
        ↓
data (repositorios, datasources, modelos)
        ↓
SQLite local / Google Drive
```

En la práctica, algunos providers y casos de uso saltan la abstracción y crean implementaciones de `data` directamente.

---

## 8. Estructura de carpetas

```
prestando/
├── android/                 # Proyecto Android (Gradle, manifiesto, firma)
├── ios/                     # Proyecto iOS (Xcode, Info.plist)
├── web/                     # Soporte web generado por Flutter
├── assets/
│   └── images/
│       └── prestando.png    # Logo e icono de la aplicación
├── lib/
│   ├── main.dart            # Punto de entrada e inicialización de SQLite
│   ├── app.dart             # MaterialApp, tema, localización y rutas
│   ├── core/
│   │   ├── constants/       # App, base de datos y API
│   │   ├── errors/          # Excepciones y fallos
│   │   ├── services/        # PDF, compartir, recibos e impresión
│   │   ├── theme/           # Temas claro y oscuro
│   │   └── utils/           # Fechas, números, validaciones y QR
│   ├── data/
│   │   ├── database/        # Apertura, esquema y migraciones SQLite
│   │   ├── datasources/
│   │   │   ├── local/       # Clientes, préstamos y pagos
│   │   │   └── remote/      # Google Auth y Google Drive
│   │   ├── models/          # Modelos de persistencia
│   │   ├── repositories/    # Implementaciones de repositorios
│   │   └── services/        # Respaldo en la nube y perfil
│   ├── domain/
│   │   ├── entities/        # Client, Loan, Payment, Receipt, Backup
│   │   ├── repositories/    # Contratos
│   │   └── usecases/        # Casos de uso por área
│   └── presentation/
│       ├── providers/       # Estado con Riverpod
│       ├── router/          # Rutas nombradas
│       ├── screens/         # Pantallas por módulo
│       └── widgets/         # Componentes comunes
└── test/
    └── widget_test.dart     # Prueba de plantilla, no representa la app
```

---

## 9. Base de datos SQLite

### 9.1 Configuración

- Archivo: `prestando.db`.
- Versión del esquema: **5**.
- Motor: `sqflite`.
- Ubicación: directorio de bases de datos de la aplicación.
- `PRAGMA foreign_keys = ON`.
- `PRAGMA journal_mode = WAL`.
- `PRAGMA synchronous = FULL`.
- Creación del esquema en `onCreate` y migraciones incrementales en `onUpgrade` desde la versión 2 hasta la 5.

La versión 5 es la implementada actualmente. La propuesta de diseño conocida como "Prestando v6" no está implementada en este repositorio y no debe confundirse con el esquema real.

### 9.2 Tablas

| Tabla | Propósito | Campos principales |
|---|---|---|
| `clients` | Clientes del prestamista | `id`, `nombre`, `apellido`, `cedula` (único), `telefono`, `direccion`, `nota`, `fecha_registro`, `activo` |
| `loans` | Préstamos otorgados | `id`, `client_id`, `capital`, `interest_rate`, `loan_date`, `type`, `status`, `capital_paid`, `interest_paid`, `cumulative_interest`, `late_fee_rate`, `late_fee_grace_days`, `next_payment_date`, `notes`, `created_at` |
| `payments` | Pagos registrados | `id`, `loan_id`, `amount`, `capital_amount`, `interest_amount`, `late_fee_amount`, `payment_date`, `receipt_number`, `type`, `notes`, `created_at` |
| `receipts` | Recibos generados | `id`, `receipt_number` (único), `payment_id`, `loan_id`, `client_id`, `business_name`, `client_name`, `client_id_number`, `client_phone`, `payment_method`, `amount_paid`, `previous_balance`, `current_balance`, `remaining_capital`, `interest_amount`, `late_fee_amount`, `date_time`, `next_payment_date`, `is_fully_paid`, `signature`, `qr_data`, `created_at` |
| `business_settings` | Configuración del negocio | `id`, `business_name`, `logo_path`, `address`, `phone`, `email`, `rnc`, `default_cumulative_interest`, `default_loan_type`, `backup_interval_hours`, `auto_backup_enabled`, `notifications_enabled`, `dark_mode`, `language`, `default_paper_size`, `late_fee_enabled`, `late_fee_rate`, `late_fee_grace_days` |
| `backup_history` | Historial de respaldos | `id` (texto), `file_name`, `file_size`, `created_at`, `status`, `sync_status`, `google_drive_file_id`, `integrity_hash` |
| `notifications` | Notificaciones | `id`, `title`, `body`, `type`, `loan_id`, `client_id`, `is_read`, `created_at` |

Restricciones destacadas:

- `clients.cedula` es `UNIQUE`.
- `loans.type` acepta `weekly` o `monthly`.
- `loans.status` acepta `active`, `paid`, `overdue`, `defaulted` o `cancelled`.
- `payments.type` acepta `capital`, `interest` o `partial`.
- `receipts.receipt_number` es `UNIQUE`.
- `business_settings` se inicializa con una fila; el código asume que la configuración activa es la fila `id = 1`.

### 9.3 Relaciones

- `clients` 1 → N `loans` mediante `loans.client_id`.
- `loans` 1 → N `payments` mediante `payments.loan_id`.
- `payments` 1 → N `receipts` mediante `receipts.payment_id` (no existe una restricción `UNIQUE` sobre `payment_id`).
- `loans` 1 → N `receipts` mediante `receipts.loan_id`.
- `clients` 1 → N `receipts` mediante `receipts.client_id`.
- `notifications.loan_id` y `notifications.client_id` son claves foráneas opcionales.

Todas las relaciones principales usan `ON DELETE CASCADE`. Esto significa que eliminar un cliente puede eliminar en cascada sus préstamos, pagos y recibos asociados, sin que la interfaz muestre el alcance completo de la eliminación.

### 9.4 Índices

- `clients`: nombre, apellido, cédula y teléfono.
- `loans`: cliente, estado y próximo pago.
- `payments`: préstamo y fecha.

### 9.5 Elementos que no existen en el esquema

- Tabla de cuotas o calendario de amortización.
- Tabla de usuarios o roles.
- Tabla de auditoría o historial de cambios.
- Tabla de acumulación de intereses por período.
- Restricción de unicidad para `receipts.payment_id`.

---

## 10. Requisitos para ejecutar el proyecto

- Flutter SDK compatible con la resolución actual del proyecto. El `pubspec.lock` exige Flutter `>=3.47.0` y Dart `>=3.13.0`.
- Android Studio y Android SDK para ejecutar en Android. El `minSdk` se toma de `flutter.minSdkVersion`; el proyecto no lo fija explícitamente.
- Xcode y CocoaPods para ejecutar en iOS (solo en macOS). El proyecto fija `IPHONEOS_DEPLOYMENT_TARGET = 13.0`.
- Un emulador o dispositivo físico.
- Conexión a Internet solo para las funciones de Google Drive.
- Una cuenta de Google y credenciales OAuth configuradas si se desea usar el respaldo en Drive.

No se requiere Firebase ni un backend propio. La aplicación no usa un servidor intermedio.

El proyecto está orientado a Android e iOS. Existe un directorio `web/`, pero el almacenamiento principal usa `sqflite` y no se verificó el funcionamiento de la aplicación en navegador.

---

## 11. Instalación y ejecución

```bash
git clone git@github.com:yerytech/prestando.git
cd prestando
flutter doctor
flutter pub get
flutter run
```

Para seleccionar un dispositivo específico:

```bash
flutter devices
flutter run -d <device-id>
```

Para Android:

```bash
flutter run -d android
```

Para iOS (macOS):

```bash
cd ios
pod install
cd ..
flutter run -d ios
```

No es necesario ejecutar `build_runner`: el proyecto no usa archivos generados por Riverpod ni por `freezed`.

La base de datos se crea automáticamente en el primer arranque. No hay un script de migración manual ni un archivo SQL externo.

---

## 12. Dependencias y servicios externos que requieren configuración

### 12.1 Google Cloud y Google Drive

Para usar el inicio de sesión con Google y los respaldos en Drive:

1. Crear un proyecto en [Google Cloud Console](https://console.cloud.google.com/).
2. Habilitar la API de Google Drive.
3. Configurar la pantalla de consentimiento OAuth.
4. Crear credenciales OAuth 2.0 para Android y, si se usa iOS, para iOS.

#### Android

- El paquete de la aplicación es `com.yerytech.prestando`.
- Se debe registrar la huella SHA-1 del certificado de firma en el cliente OAuth de Android.
- La aplicación incluye huellas SHA-1 de referencia en los mensajes de error de autenticación para facilitar la configuración.
- No se usa `google-services.json` ni Firebase.

#### iOS

En `ios/Runner/Info.plist` existen marcadores de posición que deben reemplazarse:

- `YOUR_CLIENT_ID` en el esquema de URL de Google Sign-In.
- `YOUR_IOS_CLIENT_ID` en `GIDClientID`.

Sin esas credenciales, el inicio de sesión con Google y el respaldo en Drive no funcionarán en iOS.

#### Alcances de Google Drive

El código contiene dos alcances distintos:

- `https://www.googleapis.com/auth/drive.file`, usado por `GoogleDriveDataSource` y la implementación secundaria de respaldo.
- `https://www.googleapis.com/auth/drive.appdata`, usado por `CloudBackupService`, que es el flujo principal de la pantalla de respaldos.

Ambos alcances deben estar permitidos por la configuración OAuth del proyecto. La existencia de dos implementaciones con alcances diferentes es una limitación conocida.

### 12.2 Android

El manifiesto declara:

- `INTERNET` y `ACCESS_NETWORK_STATE`.
- Permisos de Bluetooth (`BLUETOOTH`, `BLUETOOTH_ADMIN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_SCAN`), aunque la impresión Bluetooth no está implementada.
- Permisos de almacenamiento, incluido `MANAGE_EXTERNAL_STORAGE`.
- `android:usesCleartextTraffic="true"`.

La configuración de firma de Android usa credenciales de keystore con valores de respaldo en `android/app/build.gradle.kts`. Esos valores deben reemplazarse por una configuración segura antes de publicar.

### 12.3 Assets e iconos

- El logo de la aplicación está en `assets/images/prestando.png`.
- `flutter_launcher_icons` está configurado para generar iconos de Android e iOS a partir de esa imagen.
- Si se cambia el logo, se deben regenerar los iconos con la herramienta correspondiente.

### 12.4 Servicios que no se usan

- No hay integración con Firebase.
- No hay backend, API propia ni base de datos remota.
- No hay servicio de notificaciones push.
- No hay integración real con impresoras Bluetooth.
- No hay pasarela de pagos.

---

## 13. Limitaciones conocidas y advertencias importantes

### 13.1 Funcionales

- No se pueden editar ni eliminar préstamos desde la interfaz.
- No se pueden editar ni eliminar pagos desde la interfaz.
- La eliminación de un cliente desde su pantalla de detalle solo cierra la pantalla; no elimina el registro. La eliminación funciona desde el listado.
- El calendario muestra pagos registrados, no cuotas ni vencimientos.
- No existen cuotas, cronograma de amortización ni cálculo de próxima cuota por período.
- No se generan reportes.
- El modo oscuro no se conserva al reiniciar la aplicación.
- Las notificaciones no se programan ni se entregan.
- La impresión térmica no es directa por Bluetooth; usa el diálogo de impresión del sistema.

### 13.2 Cálculos y datos

- `Loan.accruedInterest` puede duplicar el interés base en determinados escenarios, porque parte del interés calculado y vuelve a sumar períodos.
- El próximo pago avanza un período por cada pago registrado, sin considerar si el pago correspondía a varias cuotas.
- El dashboard calcula "Recuperado" sumando `capital_paid`, no el total efectivamente cobrado (capital + interés + mora).
- La consulta de préstamos vencidos (`getOverdueCount`) cuenta tanto los préstamos con estado `overdue` como los `active`.
- La edición de un cliente reconstruye la entidad sin conservar `fechaRegistro` ni `activo`, por lo que esos valores pueden reiniciarse.
- La eliminación en cascada puede borrar préstamos, pagos y recibos sin una advertencia detallada.

### 13.3 Respaldos

- La restauración desde archivo local no está disponible en la interfaz.
- El respaldo automático no se ejecuta por sí solo.
- La copia de `prestando.db` en modo WAL puede no incluir las transacciones más recientes.
- La restauración desde Drive puede vaciar las tablas y no importar los datos debido al doble anidamiento del JSON.
- Los respaldos no están cifrados.
- Existen dos implementaciones de Drive con alcances y flujos diferentes.
- El inicio de sesión silencioso de Google puede sobrescribir el nombre del negocio con el nombre del perfil de Google.

### 13.4 Seguridad y privacidad

- La aplicación no tiene autenticación de acceso. Cualquier persona con acceso al dispositivo puede abrirla y ver los datos.
- La base de datos SQLite no está cifrada.
- Los respaldos en Drive no están cifrados por la aplicación.
- El manifiesto de Android solicita `MANAGE_EXTERNAL_STORAGE` y permite tráfico HTTP en claro.
- Se declaran permisos de Bluetooth que no se utilizan.
- La configuración de firma de Android contiene credenciales de respaldo en el código.
- Los logs de autenticación pueden incluir correo electrónico e identificadores de cuenta.
- Las credenciales OAuth de iOS son marcadores de posición y deben configurarse antes de usar Google Sign-In.

### 13.5 Calidad y pruebas

- `test/widget_test.dart` es la plantilla original del contador de Flutter y no prueba la aplicación real. No existe una suite de pruebas funcionales.
- El proyecto mezcla `ChangeNotifierProvider`, `StateProvider` y `NotifierProvider`, y varios providers crean dependencias concretas directamente.
- Los modelos de `data` contienen SQL y lógica de persistencia, mientras que algunas entidades de dominio contienen cálculos de negocio.
- Varias dependencias declaradas no se usan en el flujo actual.

---

## Licencia

Todos los derechos reservados.

---

> **Nota de alcance:** este documento se elaboró mediante inspección estática del repositorio. No certifica que la aplicación compile en todos los entornos ni que las pruebas pasen.
