# Contributing to Hydroxy RC (Remote Controller & Web UI)

Hydroxy RC (`hydroxy_controllers/hydroxy_rc`) is the cross-platform Flutter remote controller and Web UI for managing a running `hydroxy_daemon` over HTTP.

*(Pure Flutter/Dart — no Rust toolchain is required to develop or build Hydroxy RC.)*

---

## Development Setup

1. Install [Dart & Flutter](https://docs.flutter.dev/install#get-started) and platform build dependencies.
2. Install [Just](https://just.systems).
3. Generate Freezed files in the shared [`hydroxy_cui`](../../hydroxy_cui/CONTRIBUTING.md) package (run in the background during development):
   ```bash
   cd ../../hydroxy_cui
   just f_w
   ```
4. Inside `hydroxy_controllers/hydroxy_rc`, run the Freezed / JSON codegen watcher:
   ```bash
   just f_w
   ```
5. Run the app:
   ```bash
   just run    # Default device
   just rl     # Linux desktop
   just rc     # Chrome (Web UI)
   ```

### Useful Just Recipes
```bash
just --list               # List all available recipes
just build_android_apk    # Build Android release APK
just build_release_web    # Build Web UI and copy to ~/.local/share/hydroxy_torrent/web_ui/
just clean                # Clean Flutter build artifacts
```

---

## Building Hydroxy RC for Flatpak (Local Tooling)

Run these commands inside `hydroxy_controllers/hydroxy_rc/flatpak`:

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
     --user -y
   ```
3. Compile app and prepare local repository:
   ```bash
   flatpak-builder --repo=repo --force-clean --sandbox --user build io.gitlab.ForTheCommunity.hydroxy_rc.yml
   ```
4. Build `.flatpak` bundle:
   ```bash
   flatpak build-bundle repo hydroxy_rc.flatpak io.gitlab.ForTheCommunity.hydroxy_rc
   ```
5. Install and run locally:
   ```bash
   flatpak install ./hydroxy_rc.flatpak --user -y
   flatpak run io.gitlab.ForTheCommunity.hydroxy_rc
   ```
6. Lint check (optional):
   ```bash
   flatpak install flathub org.flatpak.Builder --user -y
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest io.gitlab.ForTheCommunity.hydroxy_rc.yml
   flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo repo
   ```

---

## Building Hydroxy RC for Flatpak (Isolated Container)

Inside `hydroxy_controllers/hydroxy_rc/flatpak`:

```bash
{..<PATH>..}/flatpak-flutter.py flatpak-flutter.yml
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install flathub \
  org.freedesktop.Platform//25.08 \
  org.freedesktop.Sdk//25.08 \
  org.freedesktop.Sdk.Extension.llvm20/x86_64/25.08 \
  org.flatpak.Builder \
  --user -y
flatpak run --command=flathub-build org.flatpak.Builder --install io.gitlab.ForTheCommunity.hydroxy_rc.yml
```
