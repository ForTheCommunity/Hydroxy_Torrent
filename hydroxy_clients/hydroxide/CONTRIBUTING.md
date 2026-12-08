# Contributing to Hydroxide (Standalone Client)

Hydroxide (`hydroxy_clients/hydroxide`) is the standalone cross-platform BitTorrent GUI client built with **Flutter**, **Rust**, and **Flutter Rust Bridge**.

> **Note:** Check [`.current_versions.txt`](./.current_versions.txt) for the exact **Flutter** and **Rust** versions used by this app.

---

## Development Setup

1. Install [Dart & Flutter](https://docs.flutter.dev/install#get-started) and platform build dependencies.
2. Install [Rust](https://www.rust-lang.org/tools/install).
3. Install [Flutter Rust Bridge](https://cjycode.com/flutter_rust_bridge/quickstart).
4. Install [Just](https://just.systems).
5. Generate Freezed files in the shared [`hydroxy_cui`](../../hydroxy_cui/CONTRIBUTING.md) package (run in the background during development):
   ```bash
   cd ../../hydroxy_cui
   just f_w
   ```
6. Inside `hydroxy_clients/hydroxide`, run the Flutter Rust Bridge watcher if you edit Rust FFI APIs (`rust/src/api/`):
   ```bash
   just frb_w
   ```
7. Run the app:
   ```bash
   just run        # Default device
   just rl         # Linux desktop
   ```

### Useful Just Recipes
```bash
just --list              # List all available recipes
just build_android_apk   # Build universal release APK
just build_split_apk     # Build split-per-ABI release APKs
just build_appimage      # Build Linux x86_64 AppImage
just clean               # Clean Flutter and Rust build caches
```

---

## Building Hydroxide for Flatpak (Local Tooling)

Run these commands inside `hydroxy_clients/hydroxide/flatpak`:

1. Generate Flatpak offline sources using [Flatpak-Flutter](https://github.com/TheAppgineer/flatpak-flutter):
   ```bash
   {..<PATH>..}/flatpak-flutter.py flatpak-flutter.yml
   ```
2. Add Flathub and install required runtime & SDK extensions:
   ```bash
   flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
   flatpak install flathub \
     org.freedesktop.Platform//25.08 \
     org.freedesktop.Sdk//25.08 \
     org.freedesktop.Sdk.Extension.llvm20/x86_64/25.08 \
     org.freedesktop.Sdk.Extension.rust-stable/x86_64/25.08 \
     --user -y
   ```
3. Compile app and prepare local repository:
   ```bash
   flatpak-builder --repo=repo --force-clean --sandbox --user build io.gitlab.ForTheCommunity.hydroxy_torrent.yml
   ```
4. Build `.flatpak` bundle:
   ```bash
   flatpak build-bundle repo hydroxy_torrent.flatpak io.gitlab.ForTheCommunity.hydroxy_torrent
   ```
5. Install and run locally:
   ```bash
   flatpak install ./hydroxy_torrent.flatpak --user -y
   flatpak run io.gitlab.ForTheCommunity.hydroxy_torrent
   ```
6. Lint check (optional):
   ```bash
   flatpak install flathub org.flatpak.Builder --user -y
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest io.gitlab.ForTheCommunity.hydroxy_torrent.yml
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo repo
   ```

---

## Building Hydroxide for Flatpak (Isolated Container)

Inside `hydroxy_clients/hydroxide/flatpak`:

1. Generate offline sources with `flatpak-flutter.py`:
   ```bash
   {..<PATH>..}/flatpak-flutter.py flatpak-flutter.yml
   ```
2. Install required runtime, extensions, and `org.flatpak.Builder`:
   ```bash
   flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
   flatpak install flathub \
     org.freedesktop.Platform//25.08 \
     org.freedesktop.Sdk//25.08 \
     org.freedesktop.Sdk.Extension.llvm20/x86_64/25.08 \
     org.freedesktop.Sdk.Extension.rust-stable/x86_64/25.08 \
     org.flatpak.Builder \
     --user -y
   ```
3. Build and install in an isolated Flathub-like container:
   ```bash
   flatpak run --command=flathub-build org.flatpak.Builder --install io.gitlab.ForTheCommunity.hydroxy_torrent.yml
   ```

*(You can also use the shortcuts in [`flatpak/justfile`](./flatpak/justfile): `just build`, `just install`, `just run`, `just lint_check`, `just s_build`.)*
