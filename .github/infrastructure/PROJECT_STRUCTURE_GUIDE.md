# CGM Flutter App - Production Folder Structure Guide

This document defines the complete production-ready folder structure for the CGM healthcare app.

Tech Stack:
- Flutter
- Riverpod
- GoRouter
- Firebase Auth
- Node.js
- Express
- MongoDB
- BLE (flutter_blue_plus)
- Isar Offline DB

---

# Architecture Goals

The project must follow:

- Clean Architecture
- Feature-Based Modular Structure
- Repository Pattern
- Separation of Concerns
- Scalable Enterprise Structure
- Production-Level Maintainability

---

# FRONTEND STRUCTURE (Flutter)

Create the following structure inside `lib/`

```txt
lib/
│
├── app/
│   ├── app.dart
│   ├── router.dart
│   │
│   ├── routes/
│   │   ├── app_routes.dart
│   │   └── route_names.dart
│   │
│   ├── theme/
│   │   ├── app_colors.dart
│   │   ├── app_text_styles.dart
│   │   ├── app_theme.dart
│   │   └── dimensions.dart
│   │
│   └── config/
│       ├── env.dart
│       └── app_config.dart
│
├── core/
│   │
│   ├── constants/
│   │   ├── api_constants.dart
│   │   ├── ble_constants.dart
│   │   ├── app_constants.dart
│   │   └── storage_constants.dart
│   │
│   ├── services/
│   │   ├── api_service.dart
│   │   ├── secure_storage_service.dart
│   │   ├── notification_service.dart
│   │   ├── connectivity_service.dart
│   │   ├── permission_service.dart
│   │   └── logger_service.dart
│   │
│   ├── network/
│   │   ├── dio_client.dart
│   │   │
│   │   ├── interceptors/
│   │   │   ├── auth_interceptor.dart
│   │   │   └── logger_interceptor.dart
│   │   │
│   │   └── network_checker.dart
│   │
│   ├── storage/
│   │   ├── isar_service.dart
│   │   ├── local_cache_service.dart
│   │   └── shared_pref_service.dart
│   │
│   ├── errors/
│   │   ├── exceptions.dart
│   │   ├── failures.dart
│   │   └── error_handler.dart
│   │
│   ├── utils/
│   │   ├── date_formatter.dart
│   │   ├── glucose_utils.dart
│   │   ├── validators.dart
│   │   ├── extensions.dart
│   │   └── debounce.dart
│   │
│   └── widgets/
│       ├── app_button.dart
│       ├── app_textfield.dart
│       ├── loading_widget.dart
│       ├── error_widget.dart
│       ├── app_dialog.dart
│       └── bottom_sheet.dart
│
├── shared/
│   │
│   ├── models/
│   │   ├── user_model.dart
│   │   ├── api_response_model.dart
│   │   └── pagination_model.dart
│   │
│   ├── providers/
│   │   ├── auth_provider.dart
│   │   ├── connectivity_provider.dart
│   │   └── theme_provider.dart
│   │
│   └── widgets/
│       ├── app_scaffold.dart
│       ├── custom_appbar.dart
│       └── empty_state.dart
│
├── features/
│   │
│   ├── splash/
│   │   ├── presentation/
│   │   │   └── screens/
│   │   │       └── splash_screen.dart
│   │   │
│   │   └── providers/
│   │       └── splash_provider.dart
│   │
│   ├── auth/
│   │   │
│   │   ├── data/
│   │   │   ├── datasource/
│   │   │   │   ├── auth_remote_datasource.dart
│   │   │   │   └── auth_local_datasource.dart
│   │   │   │
│   │   │   ├── models/
│   │   │   │   ├── login_request_model.dart
│   │   │   │   ├── register_request_model.dart
│   │   │   │   └── auth_response_model.dart
│   │   │   │
│   │   │   └── repository/
│   │   │       └── auth_repository_impl.dart
│   │   │
│   │   ├── domain/
│   │   │   ├── entities/
│   │   │   ├── repository/
│   │   │   └── usecases/
│   │   │
│   │   ├── presentation/
│   │   │   ├── screens/
│   │   │   │   ├── login_screen.dart
│   │   │   │   ├── register_screen.dart
│   │   │   │   ├── forgot_password_screen.dart
│   │   │   │   ├── otp_screen.dart
│   │   │   │   └── reset_password_screen.dart
│   │   │   │
│   │   │   ├── widgets/
│   │   │   │   ├── auth_textfield.dart
│   │   │   │   └── social_login_buttons.dart
│   │   │   │
│   │   │   └── providers/
│   │   │       └── auth_controller.dart
│   │   │
│   │   └── providers/
│   │       └── auth_provider.dart
│   │
│   ├── onboarding/
│   │
│   ├── cgm/
│   │   │
│   │   ├── ble/
│   │   │   ├── ble_manager.dart
│   │   │   ├── ble_service.dart
│   │   │   ├── ble_parser.dart
│   │   │   └── ble_device_handler.dart
│   │   │
│   │   ├── scan/
│   │   │   ├── screens/
│   │   │   ├── widgets/
│   │   │   └── providers/
│   │   │
│   │   ├── connection/
│   │   │   ├── screens/
│   │   │   ├── widgets/
│   │   │   └── providers/
│   │   │
│   │   ├── sensor/
│   │   │   ├── models/
│   │   │   ├── repository/
│   │   │   └── providers/
│   │   │
│   │   └── warmup/
│   │       ├── screens/
│   │       └── providers/
│   │
│   ├── monitor/
│   │   ├── presentation/
│   │   │   ├── screens/
│   │   │   ├── widgets/
│   │   │   └── providers/
│   │   │
│   │   ├── data/
│   │   └── domain/
│   │
│   ├── data/
│   ├── discover/
│   ├── profile/
│   ├── alarms/
│   ├── notifications/
│   └── settings/
│
└── main.dart
```

---

# BACKEND STRUCTURE (Node.js + Express)

Create the following structure inside:

```txt
server/
```

```txt
server/
│
├── src/
│   │
│   ├── config/
│   │   ├── db.js
│   │   ├── env.js
│   │   ├── firebase.js
│   │   └── socket.js
│   │
│   ├── core/
│   │   ├── constants/
│   │   ├── utils/
│   │   ├── errors/
│   │   ├── logger/
│   │   └── middlewares/
│   │       ├── auth.middleware.js
│   │       ├── error.middleware.js
│   │       ├── upload.middleware.js
│   │       └── validation.middleware.js
│   │
│   ├── modules/
│   │   │
│   │   ├── auth/
│   │   │   ├── auth.controller.js
│   │   │   ├── auth.service.js
│   │   │   ├── auth.repository.js
│   │   │   ├── auth.routes.js
│   │   │   ├── auth.validation.js
│   │   │   └── auth.model.js
│   │   │
│   │   ├── users/
│   │   │   ├── user.controller.js
│   │   │   ├── user.service.js
│   │   │   ├── user.repository.js
│   │   │   ├── user.routes.js
│   │   │   └── user.model.js
│   │   │
│   │   ├── cgm/
│   │   │   ├── cgm.controller.js
│   │   │   ├── cgm.service.js
│   │   │   ├── cgm.repository.js
│   │   │   ├── cgm.routes.js
│   │   │   └── cgm.model.js
│   │   │
│   │   ├── glucose/
│   │   │   ├── glucose.controller.js
│   │   │   ├── glucose.service.js
│   │   │   ├── glucose.repository.js
│   │   │   ├── glucose.routes.js
│   │   │   └── glucose.model.js
│   │   │
│   │   ├── alarms/
│   │   ├── notifications/
│   │   ├── onboarding/
│   │   ├── analytics/
│   │   └── devices/
│   │
│   ├── websocket/
│   │   ├── socket.handler.js
│   │   ├── socket.events.js
│   │   └── socket.manager.js
│   │
│   ├── jobs/
│   │   ├── notification.job.js
│   │   ├── sensor.job.js
│   │   └── cleanup.job.js
│   │
│   ├── docs/
│   │   └── swagger.js
│   │
│   └── app.js
│
├── uploads/
│
├── .env
├── package.json
├── server.js
└── README.md
```

---

# IMPORTANT ARCHITECTURE RULES

## Frontend Rules

- Use Riverpod only
- No business logic in UI
- Use repository pattern
- Use reusable widgets
- Use feature-based architecture
- Use GoRouter only
- Use Dio for networking
- Use Isar for local storage
- BLE logic must remain separated from UI
- Use Freezed for immutable models

---

## Backend Rules

- Controllers handle request/response only
- Services contain business logic
- Repositories handle database operations
- Use Firebase Admin for auth verification
- Use Socket.IO for realtime glucose updates
- Use middleware for auth and validation
- Keep all modules isolated

---

# CGM Architecture Rules

Correct data flow:

```txt
CGM Device
   ↓
BLE Layer
   ↓
Local Isar Database
   ↓
UI Update
   ↓
Background Sync Queue
   ↓
Backend API
```

Never directly send BLE data to backend first.

---

# Naming Rules

## Files

Use:
- snake_case.dart
- snake_case.js

Examples:
- auth_controller.dart
- glucose_service.js

---

## Classes

Use:
- PascalCase

Examples:
- AuthController
- GlucoseService

---

## Variables

Use:
- camelCase

Examples:
- glucoseReading
- userProfile

---

# Required Flutter Packages

```yaml
flutter_riverpod:
go_router:
dio:
freezed_annotation:
json_annotation:
flutter_blue_plus:
firebase_auth:
firebase_core:
google_sign_in:
isar:
fl_chart:
permission_handler:
flutter_secure_storage:
```

---

# Required Backend Packages

```bash
express
mongoose
firebase-admin
jsonwebtoken
bcryptjs
dotenv
cors
socket.io
multer
node-cron
joi
winston
```

---

# Development Phases

## Phase 1
- Project setup
- Folder structure
- Theme
- Navigation
- Firebase

## Phase 2
- Authentication
- User profile
- Onboarding

## Phase 3
- BLE integration
- Sensor connection
- Warmup flow

## Phase 4
- Realtime glucose monitoring
- Graphs
- Device sync

## Phase 5
- Notifications
- Alarms
- Background tasks

## Phase 6
- Analytics
- TIR
- SD
- CV
- Reports

## Phase 7
- Testing
- Optimization
- Production release

---

# Important Notes

This is a healthcare CGM application.

Priority:
1. Reliability
2. Realtime performance
3. Offline support
4. BLE stability
5. Secure authentication
6. Accurate glucose tracking

Do not compromise architecture quality for speed.