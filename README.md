# restaurant_pos_ui

A Flutter point-of-sale user interface organized by user roles (Cashier, Admin, and Super Admin).

## Flutter Version
```text
Flutter 3.50.1 • channel stable • https://github.com
Framework • revision ae9b586f34 (3 weeks ago) • 2026-11-18 17:01:07 -0800
Engine • hash 51379e6df48ea8ee7205623b90fe66491cad8df3 (revision 4d35714800) (20 days ago) • 2026-11-18 01:50:07.000Z
Tools • Dart 3.14.0 • DevTools 2.61.0
```

## State Management & Folder Structure
* **State Management:** `setState` and `ValueNotifier`
* **Folder Structure:** `lib/` separates centralized styling (`theme/`), plain data models (`models/`), mock business logic and in-memory data stores (`services/`), and role-grouped screens (`screens/cashier/`, `screens/admin/`, `screens/super_admin/`).

## Default Test Accounts
Use the following pre-loaded credentials to test role- and branch-based access:

| Role | Username | Password | Branch |
| :--- | :--- | :--- | :--- |
| Cashier | `cashier` | `1234` | `main_branch` |
| Admin | `admin` | `1234` | `main_branch` |
| Super Admin | `superadmin` | `1234` | All (`null`) |

## Steps to Run
1. Clone this repository.
2. Run `flutter pub get` in the project root.
3. Run `flutter run` to start the application.

## Tested Devices
* Android Emulator
