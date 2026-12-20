# Decisions (owner: AI 1)
Status: ACCEPTED (architecture, AI 1 or Creative Director) · PROPOSED (needs Creative Director) .

| ID | Decision | Status |
|---|---|---|
| D-001 | World rendering: top-down flat Roblox 3D world + fixed overhead camera; UI in ScreenGuis. Cheapest path to "2D feel", reuses Humanoid movement & ProximityPrompts. Alternative: pure GUI tile map. Default assumed unless overridden **before W-002/U-001 start**. | PROPOSED |
| D-002 | Single writer per profile section; services communicate via APIs/signals. | ACCEPTED |
| D-003 | Characters start at **age 1** (childhood is playable). | ACCEPTED (Creative Director) |
| D-004 | **Time is manual.** No real-time clock or speed setting. Time moves only by the **Age Up** button or by a choice that costs time (`AdvanceTime` effect). Contract v0.2. | ACCEPTED (Creative Director) |
| D-005 | Persistence via raw DataStore `UpdateAsync` + session lock + migrations; no ProfileService library (no external deps). | ACCEPTED |
| D-006 | 3 save slots; a slot = one life. | PROPOSED |
| D-007 | Code-first city generation from data; no hand-built place geometry in repo. | ACCEPTED |
| D-008 | Content (jobs, decisions, NPCs) data-driven in `server/Data/*`; effects/conditions are typed unions in `Types.luau`. | ACCEPTED |
| D-009 | Server bootstrap by manifest; absent services warn, don't crash (enables parallel development). | ACCEPTED |
| D-010 | One Age Up press = 12 game months (`Constants.ADVANCE_BUTTON_MONTHS`), stepped month by month so salary/rent/events happen in order; a pending decision interrupts the advance. | PROPOSED (derived from D-004) |
| D-011 | M1 content covers ages 1–30; Advance stops at `MVP_MAX_AGE` (30) with `END_OF_CONTENT`. Death/legacy is M5. | PROPOSED |

## Open questions for the Creative Director
1. D-001 top-down 3D as "2D"? 2. D-006 three slots? 3. D-010 Age Up = 1 year (or prefer 1 month)? 4. D-011 content cap at 30? 5. Art direction (AI 4 defaults to flat, high-contrast, mobile-readable). 6. Tone: light/comedic vs. grounded.
