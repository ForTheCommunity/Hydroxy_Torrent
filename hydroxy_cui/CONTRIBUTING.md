# Contributing to Hydroxy CUI (Common Flutter UI)

Hydroxy CUI (`hydroxy_cui`) is the shared Flutter UI package used by both **Hydroxide** (`hydroxy_clients/hydroxide`) and **Hydroxy RC** (`hydroxy_controllers/hydroxy_rc`).

---

## Development Setup

1. Install [Dart & Flutter](https://docs.flutter.dev/install#get-started).
2. Install [Just](https://just.systems).
3. Inside `hydroxy_cui`, fetch dependencies and run the Freezed build watcher:
   ```bash
   flutter pub get
   just f_w
   ```
   *(Or run a one-shot build: `dart run build_runner build --delete-conflicting-outputs`.)*

> **Important:** `*.freezed.dart` files are gitignored, so `build_runner` must be run in `hydroxy_cui` before building either `hydroxide` or `hydroxy_rc`. Keep `hydroxy_cui/pubspec.lock` committed whenever you update dependencies (required for offline Flatpak and F-Droid builds).
