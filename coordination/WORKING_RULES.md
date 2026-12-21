# Working Rules — save usage, avoid failing code (owner: AI 1)
Read after CLAUDE.md. Goal: no wasted questions, no wasted re-reads, no code that fails at first run.

## 1. Don't ask — decide
- Answer from the repo first: `CLAUDE.md`, `coordination/BUILD_ORDER.md`, `docs/API_CONTRACTS.md`, `coordination/TASKS_M1.md`, `docs/DECISIONS.md`. A question those already answer is wasted usage.
- Missing detail inside your own files: pick the simplest option that fits the contracts, note it as `Assumption:` in your handoff, and keep going.
- Never ask the human about: names, code style, file layout inside your owned files, tuning numbers (use sane defaults in `Constants`/data), or whether you may proceed.
- Ask the human only for: a design/scope decision, or an action only a human can do (Studio playtest, publish, API access). Send **one batched message** with a recommended default for each item.
- Contract gap or ambiguity: write a proposal in `coordination/HANDOFFS.md`, use the most conservative reading or switch to another READY task. Do not stall in chat.

## 2. Read less, write once
- Read only the files your task lists. Don't re-read a file you wrote this session. No whole-repo scans or exploratory searches.
- Write each module in one go; don't paste code in chat. No refactors, renames or reformatting outside your task.

## 3. Write code that doesn't fail
Copy exact names, argument orders and error codes from `API_CONTRACTS.md` and `shared/Types.luau`; never guess a signature.
- **Rojo mapping:** `Foo.luau` = ModuleScript, `Foo.server.luau` = Script, `Foo.client.luau` = LocalScript. A service file name must equal its `ServiceManifest` name exactly.
- **Service shape:** return a table with optional `Init(registry)` / `Start(registry)`. Never require other services at require-time; use `registry.Get/TryGet` inside Init/Start/handlers. Don't spawn threads in Init.
- **Task library only:** `task.spawn/wait/delay`, never `wait/spawn/delay`. No `loadstring`, no deprecated APIs.
- **No yielding in `FireSync` handlers** (no `task.wait`, DataStore, `WaitForChild`, `InvokeClient`). Saves run in their own thread.
- **Remotes:** bind only through `RemoteGuard.BindFunction`; handlers return `{ok=true,value=...}` or `{ok=false,code=...,error=...}`.
- **Client calls:** `InvokeServer` can fail or hang. Wrap in `pcall`, handle `ok=false`, never compute authoritative values.
- **Saved data:** plain tables only (strings, numbers, booleans; string keys or dense arrays). No Instances, `Vector3`, functions, NaN/inf, sparse arrays or mixed keys. Convert in data modules, never in the profile.
- **DataStore:** only inside SaveService, in `pcall` with retries, and degrade gracefully when API access is off in Studio.
- **Randomness:** server only; `Random.new(seed)` for anything that must be reproducible per profile.
- **Luau syntax:** `~=` not `!=`; compound `+=`; `//` is floor division; `continue` exists; no `goto`, no `++`; `#t` is unreliable on arrays with holes; arrays/strings start at 1.
- **Types:** `--!strict` for pure modules, `--!nonstrict` allowed for Instance-heavy code. If the type checker fights you, use a local `any`, don't write giant casts.
- **Geometry:** Parts only (anchored; `CanQuery=false` where possible). No `rbxassetid`, free models or toolbox assets.
- **UI:** `ResetOnSpawn=false`, touch targets ≥ 44px, build from `Theme`, no per-frame list rebuilds.
- **Never edit** `default.project.json`, `src/shared`, `Main.*.luau`, `Core/`, or others' files. Propose instead.
- Follow `BUILD_ORDER.md` §2 (world-ready) and D-013 (no hard locks) in every line you write.

## 4. Before handoff (one pass, then stop)
1. Syntax: if `luau-compile` is on your PATH run `bash tools/check-luau.sh`. Installing it is optional: try once from the Luau releases page, skip if it fails.
2. Re-read your own diff once for: wrong `require` paths, wrong manifest names, missing `Init/Start`, signature mismatches with the contract, yields inside sync handlers, hardcoded world ids, age/skill locks.
3. Run the pure-logic tests with the in-repo runner once it exists (Q-001).
4. State the test tier honestly (Implemented / Tested / Needs human playtest).

## 5. When something fails
- Max **two** fix attempts for the same cause. On the third, stop: write the error text and what you tried into `HANDOFFS.md`/`BLOCKERS.md`, then take another task or finish.
- Never fix by loosening a contract, deleting validation, or editing another agent's files.

## 6. Keep reports short
Final report ≤ 15 lines, no code, no repeated summaries. Handoff notes follow the template exactly.
