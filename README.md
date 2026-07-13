# Prestando

Aplicación profesional para la gestión de préstamos, diseñada para pequeños emprendedores y prestamistas informales en República Dominicana.

## Características

- **Gestión de clientes** — Registro, búsqueda, edición y eliminación de clientes.
- **Gestión de préstamos** — Creación de préstamos con cálculo de intereses, plazos semanales/mensuales.
- **Registro de pagos** — Control de pagos por cuota, generación de recibos.
- **Dashboard** — Resumen con estadísticas, gráficos y métricas clave.
- **Calendario** — Visualización de pagos programados en vista calendario.
- **Impresión térmica** — Impresión de recibos en impresoras Bluetooth.
- **Generación de PDF** — Exportación de recibos y reportes.
- **Respaldos en Google Drive** — Backup y restauración de la base de datos.
- **Código QR** — Generación de códigos QR para recibos.
- **Notificaciones** — Recordatorios de pagos próximos.
- **Tema oscuro/claro** — Soporte para modo claro y oscuro.
- **Autenticación** — Inicio de sesión con Google.

## Tecnologías

- **Flutter** — SDK `^3.12.2`
- **Riverpod** — Manejo de estado
- **SQLite (sqflite)** — Base de datos local
- **Google Drive API** — Respaldos en la nube
- **Google Sign-In** — Autenticación
- **Bluetooth (flutter_blue_plus)** — Impresión térmica
- **PDF (pdf/printing)** — Generación de documentos
- **fl_chart** — Gráficos del dashboard
- **table_calendar** — Vista calendario

## Requisitos

- Flutter SDK `^3.12.2`
- Dart SDK `^3.12.2`
- Android SDK 21+
- iOS 12+

## Instalación

```bash
git clone git@github.com:yerytech/prestando.git
cd prestando
flutter pub get
flutter run
```

## Estructura

```
lib/
├── core/           # Constantes, errores, tema, utilidades
├── data/           # Base de datos, datasources, repositorios, modelos
├── domain/         # Entidades, repositorios, casos de uso
└── presentation/   # Providers, router, screens, widgets
```

## Configuración

### Google Sign-In / Google Drive

1. Crea un proyecto en [Google Cloud Console](https://console.cloud.google.com/).
2. Configura las credenciales OAuth 2.0 para Android y iOS.
3. Reemplaza `YOUR_CLIENT_ID` y `YOUR_IOS_CLIENT_ID` en `ios/Runner/Info.plist`.
4. No requiere Firebase. La autenticación usa Google Sign-In directamente y el backup usa Google Drive API.

## Licencia

Todos los derechos reservados.
