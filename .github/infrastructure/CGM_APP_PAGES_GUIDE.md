# CGM Flutter App - Complete Pages & Flows Guide

This document defines all pages, navigation flows, features, widgets, and functionality for the production-ready CGM healthcare Flutter application.

Tech Stack:
- Flutter
- Riverpod
- GoRouter
- Firebase Auth
- BLE
- Isar Offline DB
- Node.js Backend

---

# APP FLOW

```txt
Splash
  ↓
Auth
  ↓
Onboarding
  ↓
CGM Guide
  ↓
Sensor Connect
  ↓
Home Dashboard
```

---

# MAIN APP STRUCTURE

The app contains:

1. Splash
2. Authentication
3. Onboarding
4. CGM Connection Guide
5. Sensor Connection
6. Home Dashboard
7. Monitor
8. Data
9. Discover
10. Profile
11. Settings
12. Notifications
13. Device History
14. Analytics

---

# 1. SPLASH SCREEN

## Purpose
- Initialize app
- Check login state
- Check onboarding completed
- Check sensor connected
- Load cached glucose data

## UI
- App logo centered
- Dark background
- Loading indicator

## Logic

### If not logged in
→ Go to Login

### If logged in but onboarding incomplete
→ Go to Onboarding

### If CGM not connected
→ Go to CGM connection

### If onboarding and CGM connection completed
→ Go to Dashboard

---

# 2. AUTH MODULE

Authentication supports:

- Email login
- Phone login
- Google login
- Forgot password
- OTP verification
- Reset password

---

## 2.1 LOGIN SCREEN

### UI Components

- Logo
- Email/phone textfield
- Password field
- Login button
- Google login button
- Forgot password
- Register button

### Validation

- Email format
- Phone format
- Password required

### Features

- Remember session
- Loading state
- Error snackbar

---

## 2.2 REGISTER SCREEN

### Fields

- Name
- Email
- Phone
- Password
- Confirm Password

### Features

- Upload profile image
- Camera/gallery option
- Validation
- Create account

---

## 2.3 FORGOT PASSWORD SCREEN

### Fields

- Email or phone

### Features

- Send reset link
- Send OTP

---

## 2.4 OTP SCREEN

### Features

- OTP input
- Timer
- Resend OTP
- Verify OTP

---

## 2.5 RESET PASSWORD SCREEN

### Fields

- New password
- Confirm password

---

# 3. ONBOARDING MODULE

Shown only once after registration.

---

## 3.1 WELCOME SCREEN

### UI

- App intro
- Continue button

---

## 3.2 USER INFO SCREEN

### Fields

- Name
- Gender
- Age
- Weight
- Height

---

## 3.3 HEALTH QUESTIONS SCREEN

### Option Based Questions

Examples:
- Diabetic type
- Medication
- Insulin usage
- Exercise frequency

### Text Based Questions

Examples:
- Medical notes
- Goals

---

## 3.4 UNIT SELECTION SCREEN

### Options

- mg/dL
- mmol/L

Store user preference.

---

# 4. CGM CONNECTION GUIDE

Contains 3-4 intro pages.

---

## Pages

### Page 1
- What is CGM

### Page 2
- How sensor works

### Page 3
- Placement instructions

### Page 4
- Connection instructions

---

## Features

- Skip button
- Next button
- Page indicator

---

# 5. SENSOR CONNECTION MODULE

VERY IMPORTANT MODULE.

---

# 5.1 SENSOR CONNECTION SCREEN

### Features

- Enter serial number manually
- Scan QR/Barcode
- Select image from gallery
- Start connection

### Buttons

- Scan Camera
- Upload Image
- Connect

---

# 5.2 BLE SCAN SCREEN

### Features

- Start BLE scan
- Show nearby devices
- RSSI display
- Select device

### UI

- Device cards
- Loading animation

---

# 5.3 CONNECTION PROGRESS SCREEN

### Show Step-by-Step Progress

Examples:

✅ Bluetooth enabled  
✅ Device found  
✅ Connected  
✅ Services discovered  
✅ Reading sensor info  
✅ Syncing data  
✅ Ready

### Features

- Animated progress
- Retry button
- Error handling

---

# 5.4 WARMUP SCREEN

If sensor warmup is pending.

### Show

- Countdown timer
- Warmup remaining
- Sensor status

### Features

- Auto refresh
- Background timer

---

# 6. HOME DASHBOARD

Contains bottom navigation.

---

# BOTTOM NAVIGATION

Tabs:

1. Monitor
2. Data
3. + Button
4. Discover
5. Profile

Use IndexedStack to preserve state.

---

# 7. MONITOR SCREEN

MOST IMPORTANT SCREEN.

---

## Features

### Live Glucose Graph

- Real-time updates
- Smooth graph
- Zoom support
- Date filter

---

## Show Metrics

- Current glucose
- High glucose
- Low glucose
- Average glucose
- TIR
- SD
- CV
- Connected sensor SN
- Sensor expiry time

---

## Events Section

Examples:
- High glucose alert
- Low glucose alert
- Sensor disconnected

---

## Time Filters

- 3h
- 6h
- 12h
- 24h
- 7d

---

## Graph Features

- Pinch zoom
- Tooltip
- Smooth animation

---

# 8. DATA SCREEN

Shows all glucose readings.

---

## Features

### Reading List

Each row shows:
- Time
- Reading
- Increase/decrease
- Trend arrow

---

## Filters

- Date range
- Device
- High/low values

---

## Sorting

- Latest first
- Oldest first

---

# 9. DISCOVER SCREEN

Contains static educational cards.

---

## Example Cards

- What is CGM
- Diet tips
- Exercise tips
- Glucose management

---

# 10. PROFILE SCREEN

Contains user profile and settings.

---

## Sections

### User Info
- Profile image
- Name
- Email
- Phone

---

### Buttons

1. Devices
2. Alarm
3. Target
4. Settings
5. App Permissions
6. Logout

---

# 11. DEVICES SCREEN

Shows all connected CGM devices.

---

## Device Card

Show:
- Serial number
- Activation date
- Expiry date
- Status

---

## On Click

Open device history.

---

# 12. DEVICE HISTORY SCREEN

Shows glucose history of selected device.

---

## Features

- Device details
- Sensor timeline
- Glucose graph
- Events

---

# 13. ALARM SCREEN

User can configure alerts.

---

## Options

### Alert Frequency

- 15 mins
- 30 mins
- 60 mins

---

## Alert Types

- Vibration
- Sound
- Push notification

---

## Conditions

- High glucose
- Low glucose

---

# 14. TARGET SETTINGS SCREEN

User can change glucose targets.

---

## Fields

- Low target
- High target

---

## Features

- Validation
- Save settings

---

# 15. SETTINGS SCREEN

---

## Options

### Profile Edit
- Name
- Image
- Phone
- Email

---

### Unit Selection
- mg/dL
- mmol/L

---

### Onboarding Answers Edit

---

### Reset Password

---

### Logout

---

# 16. APP PERMISSION SCREEN

---

## Permissions

- Bluetooth
- Notifications
- Camera
- Location
- Storage

---

## Features

- Permission status
- Request permission

---

# 17. EVENT BOTTOM SHEET

Show popup card from bottom when important event occurs.

---

## Examples

- High glucose
- Low glucose
- Sensor disconnected
- Warmup completed

---

## Features

- Animation
- Sound
- Auto dismiss

---

# 18. NOTIFICATION SYSTEM

---

## Notification Types

- High glucose
- Low glucose
- Sensor disconnected
- Warmup complete
- Sensor expiry

---

## Features

- Push notification
- Local notification
- Background handling

---

# 19. OFFLINE SUPPORT

VERY IMPORTANT.

The app must continue working without internet.

---

## Offline Features

- Local glucose storage
- Graph rendering
- Alarm handling
- Device history

---

# 20. BLE ARCHITECTURE RULES

Do not place BLE logic inside UI.

Correct flow:

```txt
BLE Layer
   ↓
Repository
   ↓
Riverpod State
   ↓
UI
```

---

# 21. STATE MANAGEMENT RULES

Use Riverpod only.

---

## Async State

Use:
- AsyncValue
- StateNotifier
- FutureProvider
- StreamProvider

---

# 22. UI DESIGN RULES

Healthcare-style UI.

---

## Theme

- Dark background
- High contrast
- Clean spacing
- Large glucose values

---

## Colors

### Normal
Green

### High
Orange/Red

### Low
Blue/Red

---

# 23. ERROR HANDLING

Handle all cases.

---

## Examples

- Bluetooth off
- No internet
- Sensor disconnected
- Invalid sensor
- Warmup pending
- API failure

---

# 24. LOADING STATES

Every screen must have:
- loading
- success
- empty
- error

---

# 25. IMPORTANT PERFORMANCE RULES

- Avoid unnecessary rebuilds
- Use const widgets
- Cache glucose readings locally
- Paginate reading history
- Use background sync queue

---

# 26. ANALYTICS CALCULATIONS

The app should calculate:

- Average glucose
- TIR
- SD
- CV
- Daily trends

---

# 27. REALTIME FLOW

```txt
CGM Device
   ↓
BLE Layer
   ↓
Local Database
   ↓
Riverpod State
   ↓
UI Update
   ↓
Background API Sync
```

---

# 28. REQUIRED FLUTTER PACKAGES

```yaml
flutter_riverpod:
go_router:
dio:
flutter_blue_plus:
firebase_auth:
google_sign_in:
isar:
fl_chart:
permission_handler:
flutter_local_notifications:
firebase_messaging:
mobile_scanner:
image_picker:
cached_network_image:
```

---

# 29. DEVELOPMENT PRIORITY ORDER

## Phase 1
- App setup
- Theme
- Navigation
- Firebase

## Phase 2
- Authentication
- Onboarding

## Phase 3
- BLE setup
- Sensor connection

## Phase 4
- Monitor screen
- Realtime graph

## Phase 5
- Notifications
- Alarms

## Phase 6
- Analytics
- Reports

## Phase 7
- Optimization
- Production release

---

# FINAL IMPORTANT NOTE

This is a healthcare CGM application.

Priority order:

1. Reliability
2. Realtime updates
3. BLE stability
4. Offline support
5. Secure authentication
6. Accurate glucose tracking
7. Smooth UI performance

Do not compromise architecture quality.