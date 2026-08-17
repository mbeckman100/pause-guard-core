# pause-guard-core

A self-contained Solidity guard for state-changing functions. It supports a global pause, per-selector pauses, and a two-step admin transfer while leaving recovery controls available during an emergency.

Compile with a local solc 0.8.20 or newer:

```sh
./scripts/compile.sh
```

Artifacts are written to `build/`. Deployment steps live in `docs/DEPLOYMENT.md`; storage and gas notes live in `docs/GAS_NOTES.md`.
