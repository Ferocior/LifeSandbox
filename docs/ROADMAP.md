# Roadmap (owner: AI 1)

Each milestone has an exit test. Nothing from a later milestone is built early; only the **world-ready hooks** listed in `coordination/BUILD_ORDER.md` are built from day one, so that additional worlds and timelines (M6) are new data, not rewrites (D-014).

- **M0 Foundation** — repo, Rojo, contracts, task board, decisions. *Done; awaiting A-002 contract freeze.*
- **M1 "Growing up" (MVP, ages 1–30)** — character creation, Hometown city, 8 persistent NPCs, manual time (Age Up +1 month / +1 year), jobs with odds and consequences (D-013), money and rent, ≥16 decisions + consequence events, 3 save slots, functional UI. **Exit:** new game at age 1 → walk the city → reach 18+ → take a job → play to age 30 with decisions firing → save → reload resumes identically; AI 5 sign-off + human playtest.
- **M2 Stabilize & polish** — bug bash, mobile UX pass, performance budget, save hardening, balance via simulated runs, **world-readiness audit** (AI 5 + AI 1: grep for hardcoded world/building ids, check every `Data/*` module is keyed by `worldId`, check the client has no city assumptions). **Exit:** 10 full lives age 1–30 without a blocking bug; audit clean.
- **M3 Depth** — real education & skills, more careers (doctor, police, politician, business owner, and others), shops/assets/investments, richer relationships (friends, rivals, romance, family), reputation/morality system. Raises the content cap beyond 30.
- **M4 Consequences** — crime, law enforcement, courts, prison, vigilante/criminal/hacker paths; consequences ripple through reputation, relationships and careers.
- **M5 Legacy** — death, inheritance, family generations, multiple lives per slot, personal legacy.
- **M6 Worlds & timelines** — a second world as proof (different city and/or era), world choice at slot creation, per-world rules (legal ages, currency, laws, tech level), world content packs, travel only if designed. Starts only after M2; builds on the world-ready hooks, so no service rewrites.

Rule: nothing from M3+ is implemented before M2 exit. Scope changes go through the Creative Director.
