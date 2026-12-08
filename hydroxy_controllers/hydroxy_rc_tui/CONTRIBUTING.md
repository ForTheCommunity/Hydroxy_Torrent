# Contributing to Hydroxy RC TUI

Hydroxy RC TUI (`hydroxy_controllers/hydroxy_rc_tui`) is the fast, keyboard-driven terminal remote controller for `hydroxy_daemon` built with **Rust** and **Ratatui**.

---

## Development Setup

1. Install [Rust](https://www.rust-lang.org/tools/install).
2. Install [Just](https://just.systems) (optional).
3. Start `hydroxy_daemon` (or have a remote daemon reachable), then run the TUI:
   ```bash
   cargo run -p hydroxy_rc_tui
   ```

## Installing Locally
Inside `hydroxy_controllers/hydroxy_rc_tui`:
```bash
just install
# equivalent to: cargo install --path .
```

## Checks & Tests
From the repository root:
```bash
cargo check -p hydroxy_rc_tui
cargo clippy -p hydroxy_rc_tui
cargo test -p hydroxy_rc_tui
cargo fmt --check
```
