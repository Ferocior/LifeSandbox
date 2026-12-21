# Decisions (owner: AI 1)
Status: ACCEPTED (architecture, AI 1 or Creative Director) · PROPOSED (needs Creative Director) .

| ID | Decision | Status |
|---|---|---|
| D-001 | World rendering: top-down flat Roblox 3D world + fixed overhead camera; UI in ScreenGuis. Cheapest path to "2D feel", reuses Humanoid movement & ProximityPrompts. | ACCEPTED (Creative Director) |
| D-002 | Single writer per profile section; services communicate via APIs/signals. | ACCEPTED |
| D-003 | Characters start at **age 1** (childhood is playable). | ACCEPTED (Creative Director) |
| D-004 | **Time is manual.** No real-time clock or speed setting. Time moves only by the **Age Up** button or by a choice that costs time (`AdvanceTime` effect). | ACCEPTED (Creative Director) |
| D-005 | Persistence via raw DataStore `UpdateAsync` + session lock + migrations; no ProfileService library (no external deps). | ACCEPTED |
| D-006 | 3 save slots; a slot = one life. | ACCEPTED (Creative Director) |
| D-007 | Code-first city generation from data; no hand-built place geometry in repo. | ACCEPTED |
| D-008 | Content (jobs, decisions, NPCs) data-driven in `server/Data/*`; effects/conditions are typed unions in `Types.luau`. | ACCEPTED |
| D-009 | Server bootstrap by manifest; absent services warn, don't crash (enables parallel development). | ACCEPTED |
| D-010 | **The player picks the Age Up size: +1 month or +1 year** (`Constants.ADVANCE_STEPS = {1, 12}`). Either way time is stepped month by month so salary/rent/events happen in order; a pending decision interrupts the advance. | ACCEPTED (Creative Director) |
| D-011 | First-version (M1) content covers ages 1–30. Advance stops at `MVP_MAX_AGE` (30) with `END_OF_CONTENT`. Death/legacy is M5; the cap is raised as more content is built. | ACCEPTED (Creative Director) |
| D-012 | Art direction: flat, high-contrast, readable on a phone (AI 4 defines it in Theme). | ACCEPTED (default, Creative Director) |
| D-013 | **Freedom with consequences.** No hard locks by age, stat or skill: a player can try any job at any age (even 5). Requirements become lower odds, visible warnings and real consequences. Replaces the earlier age/skill gates. | ACCEPTED (Creative Director) |
| D-014 | **World-ready architecture.** Additional worlds and timelines will be added later (M6). They are not built now, but from M1 on no code hardcodes a world: content is data keyed by `worldId` (`Data/*` modules return `{ [worldId]: defs }`), the default id lives only in `Constants.DEFAULT_WORLD_ID`, the city is built per world, and the client never assumes the city. Rules: `coordination/BUILD_ORDER.md` §2. | ACCEPTED (Creative Director) |

## Still open
Tone: light/comedic vs. grounded (not blocking; writers use a neutral, lightly humorous voice until decided).
