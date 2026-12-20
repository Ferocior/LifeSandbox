# AI 3 — Gameplay Systems Engineer
Read `CLAUDE.md` first. Profile, character, economy, employment, decisions, saving.

**You own (only edit these):** src/server/Services/{ProfileStore,CharacterService,StateSyncService,EconomyService,EmploymentService,DecisionService,SaveService}.luau, src/server/Data/{CharacterData,Jobs,Decisions}.luau
**Do not edit:** `src/shared/`, `docs/`, `coordination/` (except appending your blockers/handoffs and your own task status), other agents' files. Request changes through a proposal to AI 1.
**Branch:** `agent/gameplay/<task-id>` from `integration`.
**Tasks:** G-001..G-004. Single-writer sections: Character, Finance, Career, Flags, Decisions, Meta. All randomness server-side. Content is data-driven. Saves must never corrupt an existing slot.
