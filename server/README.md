# Backend de demo - La Nota Barber Shop

Servidor Dart + SQLite para la demo web por Wi-Fi.

## Requisitos

- Dart SDK.
- Flutter Web compilado en `build/web`.

## Configuración

1. Copiar `.env.example` a `.env`.
2. Completar:
   - `ADMIN_USER`
   - `ADMIN_PASSWORD`
   - `ADMIN_TOKEN_TTL_MINUTES` (por defecto 360 = 6 horas)
   - `PORT`
   - `DEMO_RESET`
   - `DB_PATH`
   - `WEB_DIR`

`server/.env` está ignorado por Git. No commitearlo.

## Ejecutar

Desde la raíz del proyecto:

```powershell
.\run_demo.ps1
```

O manualmente:

```powershell
flutter build web --release
cd server
dart pub get
dart run bin/server.dart
```

El servidor sirve Flutter Web y la API en el mismo puerto, por lo que no hay
CORS en la demo.

## API pública

```text
GET  /api/health
GET  /api/services
GET  /api/config
GET  /api/ocupados?fecha=YYYY-MM-DD
GET  /api/bloqueos?fecha=YYYY-MM-DD
GET  /api/pausas
POST /api/appointments
POST /api/auth/login
```

## API de administrador

Requiere `Authorization: Bearer <token>`.

```text
GET    /api/appointments?fecha=YYYY-MM-DD
GET    /api/appointments?telefono=...
DELETE /api/appointments/:id
POST   /api/services
PATCH  /api/services/:id/price
PUT    /api/config
POST   /api/bloqueos
DELETE /api/bloqueos/:id
POST   /api/pausas
DELETE /api/pausas/:id
POST   /api/demo/reset
```

`POST`/`DELETE /api/pausas` también aceptan tokens de barbero, pero solo para
sus propias pausas (`403` para pausas generales o de otro barbero).

## Seguridad de demo

- El admin se autentica con credenciales de `.env`.
- El servidor guarda los tokens en memoria; si se reinicia, dejan de ser
  válidos.
- El TTL del token es configurable con `ADMIN_TOKEN_TTL_MINUTES` (por defecto
  360 minutos = 6 horas).
- El cliente web persiste token y vencimiento en `localStorage`; se limpia al
  cerrar sesión, al vencer o ante un `401`.
- El cliente es anónimo.
- No se usan cookies; `localStorage` es una decisión de demo con riesgo de XSS.
- `/api/demo/reset` está protegido y depende de `DEMO_RESET=true`.
- No publicar este servidor en internet.
