# Pause Matrix

| Call | Global pause | Selector pause | Result |
| --- | --- | --- | --- |
| `record` | off | off | writes |
| `record` | on | off | reverts `GlobalPauseActive` |
| `record` | off | on | reverts `SelectorPauseActive` |
| `clear` | on | off | reverts `GlobalPauseActive` |
| `batchRecord` | off | on | reverts `SelectorPauseActive` |
| `pause` | on | off | succeeds for admin |
| `unpause` | on | off | succeeds for admin |
| `beginAdminTransfer` | on | off | succeeds for admin |

Admin recovery functions are intentionally outside the guarded surface.
