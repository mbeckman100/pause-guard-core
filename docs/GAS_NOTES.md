# Gas and Storage Notes

These notes describe the storage layout and the measured overhead of the guard on a local solc 0.8.20 build with the optimizer enabled.

## Storage layout

- `_admin` and `_pendingAdmin` occupy two address slots.
- `_paused` packs into the same slot as the admin addresses where the compiler can do so.
- `_pausedSelectors` is a mapping from `bytes4` to `bool`; each written selector consumes one storage slot.
- `_records` is a mapping from `bytes32` to `uint256`; clearing a record writes zero and does not reclaim the slot.

## Guard overhead

- A global pause check is a single `SLOAD` on the packed pause flag.
- A selector check adds one `SLOAD` for `_pausedSelectors[msg.sig]`.
- The guard reverts before any record write, so a blocked call pays only the check and revert cost.
- Admin functions intentionally skip the guard so `unpause()` remains callable while execution is paused.

## Batch behaviour

- `batchRecord` and `batchClear` loop over calldata arrays and emit one event per item.
- Duplicate keys in a batch are processed in order; a later write wins.
- A batch that hits `RecordUnchanged` reverts the whole transaction, including earlier writes.
- Keep batches modest: event emission and storage writes dominate the cost.

## Measurement notes

- Compare `record` against a direct `SSTORE` baseline to isolate guard overhead.
- Measure cold and warm selector slots separately; the first pause of a selector is the expensive case.
- Record values are not packed with the guard flags, so large batch writes should be budgeted per key.
