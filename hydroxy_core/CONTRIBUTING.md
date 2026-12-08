# Contributing to Hydroxy Core (BitTorrent Protocol Engine)

Hydroxy Core (`hydroxy_core/`) contains the modular Rust crates that implement the BitTorrent protocol from scratch:

- `hydroxy_bencode` — Bencode encoder & decoder
- `hydroxy_config` — Cross-platform configuration, credentials, and storage target management
- `hydroxy_dht` — Distributed Hash Table (BEP 5 / BEP 32)
- `hydroxy_engine` — Core torrent manager, peer workers, WebSeeds, LPD, piece verifier, and RPC server
- `hydroxy_pwp` — Peer Wire Protocol (BEP 3, 6, 10, 11)
- `hydroxy_state` — Atomic `.hot_state` resume state persistence
- `hydroxy_storage_io` — Piece I/O, directory watcher, and Android SAF bridge interface
- `hydroxy_tracker` — HTTP, UDP (BEP 15), and WebSocket tracker clients
- `hydroxy_utils` — Torrent parsing and shared utilities

---

## Development & Testing

From the repository root:

```bash
just c          # cargo check + cargo clippy
just t          # cargo test -- --nocapture
just f          # cargo fmt
```

To test a single crate:
```bash
cargo test -p hydroxy_engine -- --nocapture
cargo test -p hydroxy_config
cargo test -p hydroxy_storage_io
```
