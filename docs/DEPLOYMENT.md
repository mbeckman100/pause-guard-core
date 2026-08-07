# Deployment Checklist

## Preflight

- Confirm `solc --version` reports 0.8.20 or newer.
- Run `./scripts/compile.sh` and keep the generated ABI with the release notes.
- Review the admin address and confirm it is a controlled account, not an externally shared key.
- Decide whether the initial state should be paused; the constructor starts unpaused.

## Deploy

1. Deploy `PauseGuard.sol` from the reviewed commit.
2. Record the deployed address and the compiler settings used for the build.
3. Verify the source and constructor arguments against the release artifact.
4. Confirm `admin()` returns the intended account.
5. Confirm `paused()` returns false before enabling guarded writes.

## Post-deploy checks

- Call `pause()` from the admin account and confirm `paused()` returns true.
- Attempt a guarded `record` call and confirm it reverts with `GlobalPauseActive`.
- Call `unpause()` and confirm the same guarded call succeeds.
- Pause the `record` selector and confirm only that selector is blocked.
- Unpause the selector and confirm normal operation resumes.

## Emergency drill

- Keep an offline runbook for the admin account.
- Test `beginAdminTransfer` and `acceptAdminTransfer` on a staging deployment.
- Verify that `cancelAdminTransfer` clears a pending transfer.
- Confirm that recovery calls remain available while the global guard is engaged.

## Operational notes

- Per-selector pauses are additive with the global pause; the global pause wins first.
- Record writes are idempotent only when the new value differs from the stored value.
- Clearing a missing or zero record reverts with `RecordUnchanged`.
