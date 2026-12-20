# Blockers (append; AI 1 resolves)

### B-001 — No Studio runtime for agents
Reporter AI1 · Task: all · Blocking: Human · Required: Studio playtests, DataStore tests · Missing: ability to execute Luau in Roblox · Data: tests/QA_PLAN checklist · Why: "Tested" claims need real execution · Mock possible: pure-logic tests only · Independent work: yes (all tasks proceed; mark "needs human playtest").

### B-002 — Creative Director decisions — **RESOLVED 2026-12-20**
D-001, D-003, D-004, D-006, D-010, D-011, D-012 decided (see docs/DECISIONS.md). Only the game's tone remains open and is not blocking.

### B-003 — GitHub remote not connected from this session — **RESOLVED 2026-12-20**
Repo live at https://github.com/Ferocior/LifeSandbox with `main`, `integration`, `agent/architect/A-001`. Remaining: set `integration` as PR base and protect `main` (human).

### B-004 — DataStore API access
Reporter AI1 · Task: G-002, Q-003 · Blocking: Human · Required: publish place; enable Studio Access to API Services · Why: save/load can't run otherwise · Mock: injectable in-memory store for pure tests · Independent work: yes.
