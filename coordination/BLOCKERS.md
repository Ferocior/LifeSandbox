# Blockers (append; AI 1 resolves)

### B-001 — No Studio runtime for agents
Reporter AI1 · Task: all · Blocking: Human · Required: Studio playtests, DataStore tests · Missing: ability to execute Luau in Roblox · Data: tests/QA_PLAN checklist · Why: "Tested" claims need real execution · Mock possible: pure-logic tests only · Independent work: yes (all tasks proceed; mark "needs human playtest").

### B-002 — Creative Director decisions D-001, D-003, D-004, D-006
Reporter AI1 · Task: W-002, U-001, G-001 · Blocking: Human · Required: approve/override in docs/DECISIONS.md · Why: affects rendering/camera and character creation · Mock: n/a · Independent work: proceed on defaults; changing later costs rework.

### B-003 — GitHub remote not connected from this session
Reporter AI1 · Task: A-001 · Blocking: Human · Required: create GitHub repo, push `integration` + `agent/architect/A-001`, set `integration` as PR base, protect `main` · Why: agents sync through GitHub · Independent work: none until pushed (others can't see local repo).

### B-004 — DataStore API access
Reporter AI1 · Task: G-002, Q-003 · Blocking: Human · Required: publish place; enable Studio Access to API Services · Why: save/load can't run otherwise · Mock: injectable in-memory store for pure tests · Independent work: yes.
