# Game Design (owner: AI 1 · authority: Creative Director)

## Vision
Live a whole life in one interconnected city. Choices carry trade-offs, risk and consequences; ethical or unethical, lawful or unlawful paths are all open (fictional). Systems should feel connected: job ↔ money ↔ stats ↔ events ↔ relationships ↔ reputation.

## MVP (Milestone M1) — "A year in the life"
Player creates a character (age 18), lives in a small city, works a job, pays rent, meets persistent NPCs, faces decisions, saves and resumes.

**In scope**
- Character creation: first/last name, gender, portrait (8 presets). Server rolls starting stats.
- Stats (0–100): health, happiness, smarts, looks, morality.
- City "Hometown": 6 locations — Home, Park, Cafe, Warehouse, Pinecrest Office, Town Hall (Town Hall is a visible, non-interactive placeholder). Walkable top-down map; enter buildings via proximity prompt.
- 8 persistent NPCs: each has home, optional job, relationship score with the player; they age yearly and may change jobs. Talk action (short dialogue, +/- relationship).
- Time: 1 tick = 1 game month; speeds pause/1×/2×/3× (see Constants). Age rises yearly. Time pauses on a pending decision.
- Employment: Barista (Cafe, $1,900/mo), Warehouse Packer (Warehouse, $2,300, health ≥ 40), Office Assistant (Office, $2,800, smarts ≥ 45). Apply → chance-based hire. Salary monthly. Quit anytime.
- Money: start $500; monthly rent $900 auto-charged; salary in; ledger (last 50). Unpaid rent sets flag `BehindOnRent` (happiness penalty); eviction is post-MVP.
- Decisions: ~10 data-driven random/conditional events, 2–3 options each, with effects (money, stats, flags, NPC relationship). Flags gate later events (consequences).
- Save/load: 3 slots, autosave (monthly cadence, throttled) + on leave; slot select screen.
- Functional UI: main menu/slots, creation, HUD (name, age, date, money, stats, speed controls), interaction menu, dialogue, job board, decision modal, notifications.

**Out of scope for M1** (architecture leaves room): education, assets/investments/businesses, crime & law enforcement, politics, family/children/generations, death/legacy, additional worlds/timelines, shops, health care, multiplayer interaction.

## Core loop
Time advances → income/expenses → random/conditional decision appears → choice → effects + flags → new opportunities/risks → repeat. Player acts between ticks: walk, enter buildings, talk, apply for jobs.

## Starter decision examples
Found a wallet (keep/return → morality, money) · Coworker asks you to cover a shift · Old friend offers a risky side gig · Unexpected medical bill · Neighbor invites you to a party · Boss offers extra hours.

## Design principles
Meaningful choices over feature count · every effect visible to the player · no dead-end menus · replayability through event conditions and NPC variation · everything data-driven where possible.
