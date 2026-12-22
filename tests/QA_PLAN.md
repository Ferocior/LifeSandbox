# QA plan (AI 5)

## Test tiers
| Tier | Covers | Who runs it |
|---|---|---|
| Pure | `tests/specs/*`: shared modules and validators | Anyone with Studio |
| Mock | Services with fake collaborators (from Q-002) | Anyone with Studio |
| Needs-human | UI, touch input, remotes, DataStore, performance | Human playtest |

Report each check as PASSED, FAILED, NOT_RUN or BLOCKED. A syntax check is not a functional pass.

## How to run
1. Sync with Rojo. `default.project.json` maps `tests/` to `ServerStorage.Tests`.
2. In the command bar: `require(game.ServerStorage.Tests.Runner).RunAll()`
3. Report the `[Tests]` summary line and every `[FAIL]` and `[UNEXPECTED PASS]` line.

## Reading results
| Output | Meaning |
|---|---|
| `[FAIL]` | Unexpected failure. Fails the run. |
| `[EXPECTED FAIL]` | An open bug reproduced as described. Still a bug. |
| `[UNEXPECTED PASS]` | The bug no longer reproduces. QA changes `knownBug` to `it`. |

Write regression tests for open bugs with `T.knownBug(bugId, name, signature, fn)`. An error without the signature counts as `[FAIL]`.

The Signal spec prints one intentional `[Signal] handler error` warning. After editing a module, reopen the place before rerunning, because `require` caches modules.

## Release gate
No integration with unresolved critical bugs, high-severity security issues, broken contracts, known data-loss risks or failed required tests. Expected failures are not counted as passes; AI 1 judges each open bug against this gate.

## Human playtest checklist
Build/commit: ____  Device (desktop/phone): ____  Tester: ____  Date: ____

| # | Check | Expected | Result | Notes |
|---|---|---|---|---|
| 1 | Create a character | Starts at age 1 | NOT_RUN | |
| 2 | Age Up +1 month | Date advances exactly one month | NOT_RUN | |
| 3 | Age Up +1 year | Date advances 12 months, age +1 | NOT_RUN | |
| 4 | Decision appears during Age Up | Time stops until resolved; no months skipped or repeated | NOT_RUN | |
| 5 | Take a job at age 5 | Allowed, with warnings and consequences (D-013) | NOT_RUN | |
| 6 | Save, leave, reload | Date, stats, money, job and pending decision unchanged | NOT_RUN | |
| 7 | Press Age Up repeatedly and fast | No duplicate advance or payment, no errors | NOT_RUN | |
| 8 | Checks 1-4 on a phone | All controls visible and tappable | NOT_RUN | |
| 9 | Server and client output | No red errors | NOT_RUN | |
