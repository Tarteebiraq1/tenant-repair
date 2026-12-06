# TenantRepair

A property maintenance app for three roles — **tenants**, **property owners** and **maintenance technicians** — built with Flutter for Android. Arabic (RTL) is the default language; English (LTR) is available from Settings.

## Workflow
Tenant reports a fault with photos → owner reviews, sets a budget and assigns a technician → technician accepts, starts work, uploads before/after photos and records labor and materials → owner approves the final cost → the request is closed and the tenant is notified. Every step is timestamped on the request timeline.

## Demo accounts (password `123456`)
| Role | Phone |
|---|---|
| Tenant — Zainab Ali Hussein | 0770 412 8835 |
| Owner — Haider Al-Jubouri | 0770 100 2244 |
| Technician — Mustafa Al-Shammari | 0772 330 8841 |

The sign-in screen also has one-tap demo buttons. New accounts can be registered for any role.

## Architecture
- `lib/core` — design tokens (blue brand palette), strings (AR/EN), icons (Lucide font), formatting.
- `lib/data` — models, SQLite schema and seed data (`sqflite`), and `AppStore`, the single state holder that persists every change before notifying the UI.
- `lib/ui` — reusable components (`widgets.dart`), role-based shell with floating tab bar, and screens per role.
- Data and photos are stored **on the device only** (SQLite + app documents folder). Passwords are salted SHA-256 hashes.
- Sample data (names, addresses, costs in IQD) is fictional, for demonstration.

## Build
The APK is built by GitHub Actions on every push to `main` (`.github/workflows/build-apk.yml`); download it from the latest **Release** or the workflow run's artifacts.

Locally:
```
flutter create --platforms=android --org iq.tenantrepair --project-name tenant_repair .
flutter pub get
flutter build apk --release
```
