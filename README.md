# Restaurant Billing & Ledger Management System

> Production-grade Flutter application for restaurant billing, GST invoicing, and ledger management with offline-first architecture.

---

## 📋 Table of Contents

1. [Prerequisites](#prerequisites)
2. [Docker Environment Setup](#docker-environment-setup)
3. [Running the Flutter Container](#running-the-flutter-container)
4. [Flutter Commands Inside Container](#flutter-commands-inside-container)
5. [Android Device Connection (ADB Passthrough)](#android-device-connection)
6. [Building APK](#building-apk)
7. [Project Architecture](#project-architecture)
8. [Module Reference](#module-reference)
9. [Data Flow &amp; Business Logic](#data-flow)
10. [Recommended Packages](#recommended-packages)
11. [Best Practices &amp; Design Decisions](#best-practices)

---

## 1. Prerequisites `<a name="prerequisites"></a>`

Your host machine needs **only two things**:

```bash
# 1. Docker
# 2. Git
```

### Install Docker on Ubuntu/Debian

```bash
# Remove old versions
sudo apt-get remove docker docker-engine docker.io containerd runc 2>/dev/null

# Install prerequisites
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg lsb-release

# Add Docker's official GPG key
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | \
  sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# Add Docker repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# Install Docker
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin

# Add your user to docker group (avoid sudo)
sudo usermod -aG docker $USER
newgrp docker

# Verify
docker --version
docker compose version
```

### Install Git

```bash
sudo apt-get install -y git
```

---

## 2. Docker Environment Setup `<a name="docker-environment-setup"></a>`

```bash
# Clone or navigate to the project
cd flutter-dev

# Build the Docker image (first time takes ~15-20 minutes)
HOST_UID=$(id -u) HOST_GID=$(id -g) docker-compose build

# This builds a container with:
#   ✓ Flutter SDK 3.27.4
#   ✓ Android SDK (API 34)
#   ✓ Java JDK 17
#   ✓ Gradle 8.5
#   ✓ Firebase CLI
#   ✓ Node.js 20
#   ✓ ADB tools
#   ✓ Git
```

---

## 3. Running the Flutter Container `<a name="running-the-flutter-container"></a>`

### Start the environment

```bash
docker compose up -d
```

### Enter the container shell

```bash
docker compose exec flutter bash
```

### Or use the helper script

```bash
source scripts/flutter-docker.sh

flutter-env-start    # Build + start
flutter-env-shell    # Enter container
```

### Project folder mounting

The `restaurant_app/` directory is mounted at `/workspace` inside the container.

- Edit files on your host with any editor (VS Code, etc.)
- Build and run inside the container
- Changes sync instantly (Docker bind mount)

```
Host:      flutter-dev/restaurant_app/   ←→   Container: /workspace/
```

---

## 4. Flutter Commands Inside Container `<a name="flutter-commands-inside-container"></a>`

```bash
# Enter container first
docker compose exec flutter bash

# Standard Flutter commands
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter run                    # Run on connected device
flutter run --release          # Release mode

# Code generation (Isar, Freezed, JSON serializable)
dart run build_runner build --delete-conflicting-outputs

# Watch mode for code generation
dart run build_runner watch --delete-conflicting-outputs

# Or from the host using helper
source scripts/flutter-docker.sh
flutter-run doctor -v
flutter-pub-get
flutter-test
```

---

## 5. Android Device Connection (ADB Passthrough) `<a name="android-device-connection"></a>`

### USB Device (Physical Phone)

1. **Enable USB Debugging** on your Android phone
2. **Connect the phone** via USB to your host machine
3. The `docker-compose.yml` mounts `/dev/bus/usb` and runs in `privileged` mode

```bash
# Inside container
adb devices
# Should show your device

flutter devices
# Should list the phone

flutter run
# Deploys to the phone
```

### Wireless ADB

```bash
# On the phone: Settings → Developer Options → Wireless Debugging
# Get the IP:PORT shown

# Inside container
adb connect 192.168.1.100:5555
adb devices

flutter run
```

### Hot Reload

Hot reload works automatically when connected via USB or wireless ADB:

```bash
flutter run
# Press 'r' for hot reload
# Press 'R' for hot restart
# Press 'q' to quit
```

---

## 6. Building APK `<a name="building-apk"></a>`

### Build Release APK

```bash
# Inside container
flutter build apk --release

# Output: build/app/outputs/flutter-apk/app-release.apk
```

### Build App Bundle (for Play Store)

```bash
flutter build appbundle --release

# Output: build/app/outputs/bundle/release/app-release.aab
```

### Export to Host

Since `restaurant_app/` is mounted, build artifacts are immediately available on your host:

```bash
# From host machine
ls flutter-dev/restaurant_app/build/app/outputs/flutter-apk/

# Or use the helper
source scripts/flutter-docker.sh
flutter-build-apk    # Builds + copies to flutter-dev/builds/
```

### Build with signing (production)

```bash
# Place your keystore in restaurant_app/android/
# Update android/app/build.gradle with signing config
flutter build apk --release
```

---

## 7. Project Architecture `<a name="project-architecture"></a>`

### Architecture Pattern: MVVM + Repository

```
┌──────────────────────────────────────────────────┐
│                      VIEW                        │
│         (Flutter Widgets / Screens)              │
├──────────────────────────────────────────────────┤
│                   VIEWMODEL                      │
│        (Riverpod StateNotifiers)                 │
│         State management + UI logic              │
├──────────────────────────────────────────────────┤
│                  REPOSITORY                      │
│        Local DB (Isar) + Sync Engine             │
│         Business logic + data access             │
├──────────────────────────────────────────────────┤
│               DATA SOURCES                       │
│    ┌─────────────┐    ┌─────────────────┐       │
│    │  Isar (Local)│    │ Firestore (Cloud)│       │
│    │  PRIMARY     │    │ SYNC LAYER      │       │
│    └─────────────┘    └─────────────────┘       │
└──────────────────────────────────────────────────┘
```

### Directory Structure

```
lib/
├── main.dart                    # Entry point
├── app.dart                     # MaterialApp configuration
│
├── core/                        # Shared infrastructure
│   ├── config/                  # App & Firebase config
│   ├── constants/               # Enums, constants
│   ├── errors/                  # Exception & Failure types
│   ├── extensions/              # Dart extensions
│   ├── routing/                 # GoRouter configuration
│   ├── theme/                   # Material 3 theme
│   ├── utils/                   # Formatters, validators, PDF utils
│   └── widgets/                 # App shell, shared widgets
│
├── database/                    # Local database layer
│   ├── database_service.dart    # Isar initialization
│   └── models/                  # Isar collection schemas
│       ├── user_model.dart
│       ├── client_model.dart
│       ├── menu_item_model.dart
│       ├── invoice_model.dart
│       ├── invoice_item_model.dart
│       ├── payment_model.dart
│       ├── ledger_entry_model.dart
│       └── sync_queue_model.dart
│
├── sync/                        # Offline-first sync engine
│   ├── sync_engine.dart         # Queue processing & Firebase push
│   ├── sync_service.dart        # High-level API for repositories
│   ├── connectivity_service.dart# Network monitoring
│   └── conflict_resolver.dart   # Last-write-wins merge
│
└── modules/                     # Feature modules (MVVM)
    ├── auth/
    │   ├── repository/auth_repository.dart
    │   ├── viewmodel/auth_viewmodel.dart
    │   └── views/
    │       ├── login_screen.dart
    │       └── pin_login_screen.dart
    │
    ├── dashboard/
    │   └── views/dashboard_screen.dart
    │
    ├── menu/
    │   ├── repository/menu_repository.dart
    │   ├── viewmodel/menu_viewmodel.dart
    │   └── views/
    │       ├── menu_list_screen.dart
    │       └── add_menu_item_screen.dart
    │
    ├── clients/
    │   ├── repository/client_repository.dart
    │   ├── viewmodel/client_viewmodel.dart
    │   └── views/
    │       ├── client_list_screen.dart
    │       ├── client_detail_screen.dart
    │       └── add_client_screen.dart
    │
    ├── invoice/
    │   ├── repository/invoice_repository.dart
    │   ├── viewmodel/invoice_viewmodel.dart
    │   ├── services/invoice_pdf_service.dart
    │   └── views/
    │       ├── invoice_list_screen.dart
    │       ├── create_invoice_screen.dart
    │       └── invoice_detail_screen.dart
    │
    ├── ledger/
    │   ├── repository/ledger_repository.dart
    │   ├── viewmodel/ledger_viewmodel.dart
    │   └── views/
    │       ├── ledger_screen.dart
    │       └── client_ledger_screen.dart
    │
    ├── payments/
    │   ├── repository/payment_repository.dart
    │   ├── viewmodel/payment_viewmodel.dart
    │   └── views/
    │       ├── payment_list_screen.dart
    │       └── record_payment_screen.dart
    │
    ├── reports/
    │   ├── repository/report_repository.dart
    │   └── views/
    │       ├── reports_screen.dart
    │       └── report_detail_screen.dart
    │
    └── settings/
        └── views/settings_screen.dart
```

---

## 8. Module Reference `<a name="module-reference"></a>`

### Authentication

| Feature                 | Implementation                                              |
| ----------------------- | ----------------------------------------------------------- |
| Firebase Email/Password | `AuthRepository.signInWithEmail()`                        |
| PIN Login               | `AuthRepository.verifyPin()` — SHA256 hashed             |
| Role-Based Access       | `AuthState.canAccessReports()`, `canManageMenu()`, etc. |
| User Roles              | Owner, Accountant, Staff                                    |

### Invoice System

| Feature         | Implementation                                     |
| --------------- | -------------------------------------------------- |
| GST Invoice     | `InvoiceTypeEnum.gst` with CGST+SGST or IGST     |
| Non-GST Invoice | `InvoiceTypeEnum.nonGst` — no tax calculation   |
| Auto-numbering  | `INV-YYYYMM-NNNN` format                         |
| PDF Generation  | `InvoicePdfService.generateInvoicePdf()`         |
| Amount in Words | `Formatters.amountInWords()` — Indian numbering |
| Status Tracking | Draft → Issued → Partially Paid → Paid          |

### GST Calculation Logic

```
Intra-State (same state):
  CGST = (Item Total × GST%) / 2
  SGST = (Item Total × GST%) / 2

Inter-State (different state):
  IGST = Item Total × GST%
```

### Ledger Auto-Update

```
Invoice Created  →  DEBIT entry  →  Balance increases (client owes more)
Payment Received →  CREDIT entry →  Balance decreases (client paid)
```

This happens automatically through the repository chain:

- `InvoiceRepository.createInvoice()` → calls `LedgerRepository.createFromInvoice()`
- `PaymentRepository.recordPayment()` → calls `LedgerRepository.createFromPayment()`
- Both update `ClientModel.outstandingBalance` via `ClientRepository.updateFinancials()`

### Sync Engine Flow

```
1. User creates/updates data
2. Repository writes to local Isar DB (instant)
3. SyncQueueModel entry is created
4. When online, SyncEngine processes the queue:
   a. Push local changes to Firestore
   b. Pull remote changes
   c. Resolve conflicts (last-write-wins)
5. Mark queue entries as completed
```

---

## 9. Data Flow `<a name="data-flow"></a>`

### Invoice Creation Workflow

```
User selects client
  → User selects items from dropdown (MenuItemModel)
  → User sets quantities
  → GST auto-calculated based on invoice type
  → User submits
    → InvoiceModel saved to Isar
    → InvoiceItemModel(s) saved to Isar
    → LedgerEntryModel (DEBIT) auto-created
    → ClientModel.outstandingBalance updated
    → SyncQueueModel entry created
    → If online: pushed to Firestore
```

### Payment Recording Workflow

```
User selects invoice
  → User enters amount and payment method
  → Validates amount ≤ balance due
  → User submits
    → PaymentModel saved to Isar
    → InvoiceModel.paidAmount updated
    → InvoiceModel.status updated (paid/partiallyPaid)
    → LedgerEntryModel (CREDIT) auto-created
    → ClientModel.outstandingBalance updated
    → SyncQueueModel entry created
```

---

## 10. Recommended Packages `<a name="recommended-packages"></a>`

| Category         | Package                             | Purpose                      |
| ---------------- | ----------------------------------- | ---------------------------- |
| State Management | `flutter_riverpod`                | Compile-safe, testable state |
| Local Database   | `isar`                            | Fast NoSQL, offline-first    |
| Cloud Database   | `cloud_firestore`                 | Real-time sync               |
| Authentication   | `firebase_auth`                   | Email/password + more        |
| Routing          | `go_router`                       | Declarative, deep-linking    |
| PDF              | `pdf` + `printing`              | Invoice generation           |
| Forms            | `flutter_form_builder`            | Complex form management      |
| Charts           | `fl_chart`                        | Dashboard visualizations     |
| Networking       | `connectivity_plus`               | Online/offline detection     |
| Security         | `flutter_secure_storage`          | PIN hash storage             |
| Serialization    | `freezed` + `json_serializable` | Immutable models             |
| Sharing          | `share_plus`                      | WhatsApp/social sharing      |
| Printing         | `esc_pos_bluetooth`               | Thermal printer support      |
| Formatting       | `intl`                            | Currency, dates, numbers     |

---

## 11. Best Practices & Design Decisions `<a name="best-practices"></a>`

### Scalability

- **Feature modules** are self-contained — add new modules without touching existing code
- **Repository pattern** isolates data access — swap Isar for SQLite without changing ViewModels
- **Result type** for error handling — no uncaught exceptions in business logic

### Offline-First

- **Local database is the source of truth** — the app works 100% offline
- **Sync queue** ensures no data loss — changes are queued and retried
- **Conflict resolution** via last-write-wins with field-level merge

### Performance

- **Isar indexes** on all queried fields for fast lookups
- **Denormalized data** (client name on invoices) to avoid joins
- **Pagination** support in all list queries

### Security

- **PIN hashing** with SHA-256 — PINs are never stored in plain text
- **Role-based access** checked at the ViewModel level
- **Firebase Auth** for cloud authentication

### Future Module Expansion

The modular architecture supports adding these without refactoring:

```
modules/
  inventory/          # Stock tracking
  purchases/          # Purchase orders
  expenses/           # Expense tracking
  attendance/         # Staff attendance
  kitchen_orders/     # KOT system
  gst_returns/        # GSTR-1, GSTR-3B
```

Each new module follows the same pattern:

```
module_name/
  ├── models/         # Data transfer objects
  ├── repository/     # Data access layer
  ├── viewmodel/      # State management
  ├── views/          # Screens
  └── widgets/        # Module-specific widgets
```

---

## Quick Start Summary

```bash
# 1. Install Docker (if not installed)
# See instructions above

# 2. Build the environment
cd flutter-dev
docker compose build

# 3. Start the container
docker compose up -d

# 4. Enter the container
docker compose exec flutter bash

# 5. Get dependencies
flutter pub get

# 6. Generate code (Isar schemas, etc.)
dart run build_runner build --delete-conflicting-outputs

# 7. Connect your Android phone (USB debugging enabled)
adb devices

# 8. Run the app
flutter run

# 9. Build release APK
flutter build apk --release
```

---

**Built for production. Designed for scale. Runs entirely in Docker.**
