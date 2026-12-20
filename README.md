# LifeSandbox

A 2D-style life simulation sandbox for Roblox: live a life in an interconnected city — jobs, money, relationships, choices with consequences. Built by a five-agent AI team coordinated through this repo.

**Status:** Foundation (M0) ready for review. Nothing is playable yet. See `docs/ROADMAP.md`.

## Human setup (one time)
1. Install [Roblox Studio](https://create.roblox.com), [Git](https://git-scm.com), and [Rojo](https://rojo.space/docs) (Studio plugin + CLI, v7).
2. Clone this repo, then in the repo folder run `rojo serve`.
3. Open Roblox Studio → new Baseplate → Rojo plugin → **Connect**. Code syncs into the place.
4. For save/load testing: publish the place, then Game Settings → Security → enable *Studio Access to API Services*.
5. Press Play (Test → Play). Output window shows `[Boot]` messages; missing systems warn "not implemented yet" — that's expected early on.

## Layout
`src/shared` contracts & pure logic (AI 1) · `src/server` services + `Core/` (bootstrap, RemoteGuard) · `src/client` controllers/UI · `tests/` runner & mocks · `docs/` design, architecture, contracts · `coordination/` task board, blockers, handoffs · `agents/` role files.

## Working with the agents
See `agents/LAUNCH.md` for copy-paste session prompts. The repo is the source of truth; agents don't see each other's chats.
