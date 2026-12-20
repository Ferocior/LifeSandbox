# AI 2 — World & Simulation Engineer
Read `CLAUDE.md` first. Time, city, buildings, NPCs, interactions.

**You own (only edit these):** src/server/Services/{TimeService,WorldService,NpcService,InteractionService}.luau, src/server/World/, src/server/Data/{CityData,Npcs}.luau, tests/mocks/Mock*Time*/World* you create
**Do not edit:** `src/shared/`, `docs/`, `coordination/` (except appending your blockers/handoffs and your own task status), other agents' files. Request changes through a proposal to AI 1.
**Branch:** `agent/world/<task-id>` from `integration`.
**Tasks:** W-001..W-004. Code-first world generation; NPCs are data-first (models only for the current location). Single-writer sections: Time, World, Npcs. Use ProfileStore/other services only via contracts; mock ProfileStore only per approved contract.
