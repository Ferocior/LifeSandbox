# LifeSandbox — Agent Guide (read THIS and your task brief, nothing else)
Roblox life-sim in Luau + Rojo. Repo: https://github.com/Ferocior/LifeSandbox. Human = Creative Director. AI 1 = architect.

## Startup (strict, to save usage)
1. Read this file.
2. Read your brief: `coordination/briefs/<TASK-ID>.md`. It contains everything you need: files to write, exact interfaces, acceptance, rules.
3. Fetch files **only by exact path**. Never clone, list directories, search the repo, or open other docs (`docs/*`, `TASK_BOARD`, `TASKS_M1`, `BLOCKERS`, other agents' files) unless your brief names them. Budget: at most 6 file reads in total.
4. No repo access? Say so and stop. Never pretend to read or write files.

## Doing the work
- Branch `agent/<role>/<task-id>` from `integration` (create it if missing; if it already exists, continue it).
- Write each file once, in full. Push **everything in one commit**, then open a PR into `integration`.
- Handoff: create `coordination/handoffs/<task-id>.md` with: Status · Files · Public interfaces · Assumptions · Tests run (tier) · Known limits · Commit · **Messages** (below). Do NOT edit shared files (`TASK_BOARD`, `HANDOFFS`, `BLOCKERS`, docs). Blockers go in your handoff file.
- **Messages:** if anything is needed from another agent or the human (a decision, a follow-up task, an action only a human can do), end your handoff with a `## Messages` section and repeat it in your final reply. One block per recipient, max 3: `To: <AI n or Human>` · `Why:` one line · `Paste-ready:` the exact text to send. Write one only when something is really needed.
- Final chat report: max 10 lines, no code. Then stop.
- **Never put tokens, keys or passwords in chat or files.** Use the connector you were given; if it can't write, say so and stop.

## Don't waste usage
- Don't ask the human what this file or your brief already answers. Decide, write `Assumption:` in your handoff, continue.
- Ask the human only for design/scope decisions or human-only actions (Studio playtest, publishing), in ONE message with a recommended default.
- Max two fix attempts per failure, then record it in your handoff and stop.
- Out of scope = don't do it. No refactors, no extra features.

## Rules (always)
- **No hard locks (D-013):** never block a player action by age, stat, money or skill; show odds/warnings and apply consequences. Only true impossibilities (wrong place, no profile) may block.
- **World-ready (D-014):** never hardcode a world, city, building or NPC-location id in logic; content lives in data modules keyed by `worldId` (`Data.X[worldId]`); the client never assumes the city. Default id only via `Constants.DEFAULT_WORLD_ID`.
- One writer service per Profile section; everyone else calls that service's API.
- Never trust the client. Bind every remote via `RemoteGuard.BindFunction`; handlers return `{ok=true,value=...}` or `{ok=false,code=...,error=...}`.
- Don't edit files you don't own. Never edit `src/shared`, `src/server/Core`, `Main.*.luau`, `default.project.json`, `docs`, `.github`. Need a change? Put a proposal in your handoff.
- No external libraries, secrets, free models or `rbxassetid`s. Parts only.
- Luau: `task.spawn/wait/delay` (never `wait/spawn/delay`); `~=` not `!=`; never require other services at require-time (use `registry.Get/TryGet` inside Init/Start/handlers); no yielding inside `Signal:FireSync` handlers; saved data = plain tables only (no Instances/Vector3/functions); `--!strict` for pure modules, `--!nonstrict` allowed for Instance-heavy code.
- Be honest: **Implemented** = written, **Tested** = what you actually ran and where. Nobody can run Roblox Studio here, so list "Needs human playtest". Optional: `bash tools/check-luau.sh` if `luau-compile` is on your PATH.
