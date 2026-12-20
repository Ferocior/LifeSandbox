# Game Design (owner: AI 1 · authority: Creative Director)

## Vision
Live a whole life in one interconnected city. Choices carry trade-offs, risk and consequences; ethical or unethical, lawful or unlawful paths are all open (fictional). Systems should feel connected: job ↔ money ↔ stats ↔ events ↔ relationships ↔ reputation.

## MVP (Milestone M1) — "Growing up"
MVP = the first small, playable version. The player starts as a **1-year-old**, grows up with a family in a small city, and reaches adulthood: first job, rent, persistent NPCs, decisions, saving and resuming. The first version's content (events, jobs, NPCs) covers **ages 1–30** (D-011); aging stops there until more content exists.

**Time is manual (D-004, D-010):** nothing happens in real time. The player presses **Age Up** and picks a size: **+1 month** or **+1 year**. Either way time is stepped month by month. Choices can also cost time. A decision that appears interrupts the advance; the player must resolve it before aging further.

**In scope**
- Character creation: first/last name, gender, portrait (8 presets). Server rolls starting stats. Starts age 1, $0.
- Stats (0–100): health, happiness, smarts, looks, morality.
- City "Hometown": 6 locations — Home, Park, Cafe, Warehouse, Pinecrest Office, Town Hall (Town Hall is a visible, non-interactive placeholder). Walkable top-down map; enter buildings via proximity prompt.
- 8 persistent NPCs: 2 parents and 1 sibling (live at Home), plus 5 others (neighbors, friends, coworkers). Each has home, optional job, relationship score with the player; they age yearly and may change jobs. Talk action (short dialogue, +/- relationship).
- Aging: age rises with game date. Decisions are age-gated (childhood, teen, adult pools).
- Employment: from age 16. Barista (Cafe, $1,200/mo part-time, age ≥ 16), Warehouse Packer (Warehouse, $2,300, age ≥ 18, health ≥ 40), Office Assistant (Office, $2,800, age ≥ 18, smarts ≥ 45). Apply → chance-based hire. Salary paid per game month worked. Quit anytime.
- Money: start $0; small money events in childhood (gifts, allowance decisions). From age 18 the player pays rent $900/month (`RENT_START_AGE`), charged per game month; unpaid rent sets flag `BehindOnRent` (happiness penalty); eviction is post-MVP. Ledger (last 50). Parents cover housing before 18.
- Decisions: **≥16** data-driven events, 2–3 options each, effects (money, stats, flags, NPC relationship, `AdvanceTime`). Pools: ≥6 childhood (1–12), ≥4 teen (13–17), ≥6 adult (18+). Flags gate ≥3 follow-up events (consequences). Tune so about one decision appears per game year.
- Schooling in M1 is only decisions that affect smarts/happiness (study, skip class, friends); a real education system is M3.
- Save/load: 3 slots, autosave on each Age Up and after each decision (throttled) + on leave; slot select screen.
- Functional UI: main menu/slots, creation, HUD (name, age, date, money, stats, **Age Up buttons: +1 Month / +1 Year**), interaction menu, dialogue, job board, decision modal, notifications.

**Out of scope for M1** (architecture leaves room): real education system, assets/investments/businesses, crime & law enforcement, politics, new family/children/generations, death/legacy, additional worlds/timelines, shops, health care, multiplayer interaction.

## Core loop
Age Up (+1 month or +1 year) → months pass (income/expenses) → a conditional decision may interrupt → choice → effects + flags → new opportunities/risks → repeat. Between Age Ups the player acts freely: walk, enter buildings, talk, apply for jobs.

## Starter decision examples
Childhood: share a toy, tell a lie to parents, a school-yard fight. Teen: found a wallet (keep/return → morality, money), a friend offers to skip class. Adult: coworker asks you to cover a shift, old friend offers a risky side gig, unexpected medical bill, boss offers extra hours.

## Design principles
Meaningful choices over feature count · every effect visible to the player · no dead-end menus · replayability through event conditions and NPC variation · everything data-driven where possible.
