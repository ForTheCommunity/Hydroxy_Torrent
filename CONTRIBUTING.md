# Contributing to HydroxyTorrent

Thank you for your interest in contributing to **HydroxyTorrent**! This repository is a monorepo containing the Rust BitTorrent engine, standalone clients, remote controllers, and shared UI library.

---

## Component Contributing Guides

Each app and library has its own dedicated contributing guide with component-specific setup, build commands, and packaging instructions (such as Flatpak):

| Component | Type | Description | Guide |
| :--- | :--- | :--- | :--- |
| **Hydroxide** | Flutter + Rust (FRB) | Standalone BitTorrent client for Android, Linux, Windows, and macOS | [hydroxy_clients/hydroxide/CONTRIBUTING.md](./hydroxy_clients/hydroxide/CONTRIBUTING.md) |
| **Hydroxy Daemon** | Rust | Headless BitTorrent background daemon with HTTP/WebSocket API & Web UI hosting | [hydroxy_clients/hydroxy_daemon/CONTRIBUTING.md](./hydroxy_clients/hydroxy_daemon/CONTRIBUTING.md) |
| **Hydroxy RC** | Flutter (Dart) | Remote controller GUI & Web UI for `hydroxy_daemon` (no Rust required) | [hydroxy_controllers/hydroxy_rc/CONTRIBUTING.md](./hydroxy_controllers/hydroxy_rc/CONTRIBUTING.md) |
| **Hydroxy RC TUI** | Rust (Ratatui) | Terminal UI remote controller for `hydroxy_daemon` | [hydroxy_controllers/hydroxy_rc_tui/CONTRIBUTING.md](./hydroxy_controllers/hydroxy_rc_tui/CONTRIBUTING.md) |
| **Hydroxy CUI** | Flutter Package | Shared Flutter UI widgets, theme, models, and state used by Hydroxide & Hydroxy RC | [hydroxy_cui/CONTRIBUTING.md](./hydroxy_cui/CONTRIBUTING.md) |
| **Hydroxy Core** | Rust Crates | Core BitTorrent engine and protocol crates (bencode, tracker, DHT, PWP, storage, etc.) | [hydroxy_core/CONTRIBUTING.md](./hydroxy_core/CONTRIBUTING.md) |

---

## General Development Setup

### 1. Fork Gitlab Repo & Clone forked Repository

- **GitLab (Development Repo):**
  ```bash
  git clone https://gitlab.com/<Your_Username>/Hydroxy_Torrent.git
  cd Hydroxy_Torrent
  ```

### 2. Prerequisites

Depending on which component you are working on, you will need some or all of the following tools:

- **Rust & Cargo:** Install via [rustup](https://rustup.rs/).
- **Flutter & Dart SDK:** Install via the [Flutter installation guide](https://docs.flutter.dev/get-started/install).
- **Flutter Rust Bridge Codegen** *(only needed for `hydroxide`)*:
  ```bash
  cargo install flutter_rust_bridge_codegen
  ```
- **Just** *(recommended command runner)*: Install via [just](https://github.com/casey/just#installation).

> **Version Reference:** See [`hydroxy_clients/hydroxide/.current_versions.txt`](./hydroxy_clients/hydroxide/.current_versions.txt) for the exact Flutter and Rust versions currently used by this repository.

---

## Root Workspace Commands (`just`)

You can run workspace-wide Rust and install commands directly from the repository root:

```bash
# List all available root recipes
just --list

# Run cargo check & clippy across the Rust workspace
just c

# Run all Rust workspace tests
just t

# Format all Rust code
just f

# Install hydroxy_daemon, hydroxy_rc_tui, and build the hydroxy_rc Web UI
just install

# Clean Rust and Flutter build artifacts
just clean
```

---

## Submitting Changes

1. Create a feature or fix branch from `main` (e.g., `git checkout -b fix/my-fix`).
2. Follow the setup, code generation, and test steps in the relevant component's `CONTRIBUTING.md`.
3. Make sure checks pass (`just c`, `just t`, `just f` for Rust; `flutter analyze` / `dart format` for Flutter).
4. Open a Merge Request on [GitLab](https://gitlab.com/ForTheCommunity/Hydroxy_Torrent/-/merge_requests).

---

## Community & License

- **Issues & Feature Requests:** [GitLab Issues](https://gitlab.com/ForTheCommunity/Hydroxy_Torrent/-/issues)
- **Matrix Chat Space:** [`#HydroxyTorrent:matrix.org`](https://matrix.to/#/#HydroxyTorrent:matrix.org)
- **License:** This project is released into the public domain under **The Unlicense** (see [LICENSE](./LICENSE)). By contributing, you agree that your contributions are released under the same terms.
