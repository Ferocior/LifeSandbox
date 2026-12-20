# Decisions (owner: AI 1)
Status: ACCEPTED (architecture, AI 1) · PROPOSED (needs Creative Director) .

| ID | Decision | Status |
|---|---|---|
| D-001 | World rendering: top-down flat Roblox 3D world + fixed overhead camera; UI in ScreenGuis. Cheapest path to "2D feel", reuses Humanoid movement & ProximityPrompts. Alternative: pure GUI tile map. Default assumed unless overridden **before W-002/U-001 start**. | PROPOSED |
| D-002 | Single writer per profile section; services communicate via APIs/signals. | ACCEPTED |
| D-003 | MVP characters start at age 18 (not birth). Birth/childhood belongs with education + family (M3/M5). | PROPOSED |
| D-004 | 1 tick = 1 game month; speeds 0–3 (30s/12s/4s per month). Tunable in Constants. | PROPOSED |
| D-005 | Persistence via raw DataStore `UpdateAsync` + session lock + migrations; no ProfileService library (no external deps). | ACCEPTED |
| D-006 | 3 save slots; a slot = one life. | PROPOSED |
| D-007 | Code-first city generation from data; no hand-built place geometry in repo. | ACCEPTED |
| D-008 | Content (jobs, decisions, NPCs) data-driven in `server/Data/*`; effects/conditions are typed unions in `Types.luau`. | ACCEPTED |
| D-009 | Server bootstrap by manifest; absent services warn, don't crash (enables parallel development). | ACCEPTED |

## Questions for the Creative Director
1. Approve D-001 (top-down 3D as "2D")? 2. Approve start-at-18 (D-003)? 3. Art direction/palette preference (AI 4 will propose flat, high-contrast, mobile-readable default)? 4. MVP tone: light/comedic vs. grounded?
