# Handoffs & Proposals (append newest at bottom)

Template — Agent · Task · Status · Files changed · Public interfaces · Dependencies · Tests actually run (tier) · Known limitations · Commit · Can proceed.

---
**AI1 · A-001 · IN_REVIEW** · Files: entire foundation (see repo) · Interfaces: docs/API_CONTRACTS.md v0.1, src/shared/* · Deps: none · Tests: JSON validity of default.project.json only; Luau not compiled or run in Studio · Limits: contracts are draft until Creative Director approves; no services exist yet · Commit: see `git log agent/architect/A-001` · Can proceed after A-002: AI2, AI3, AI4, AI5 (wave 1 per TASK_BOARD).

---
**AI1 · A-001 rev2 · IN_REVIEW · 2026-12-20** · Creative Director decisions applied: D-003 start age 1, D-004 manual time (no speed). Contracts v0.2 (see API_CONTRACTS changelog). Files: src/shared/{Constants,Types,ProfileTemplate,Remotes,Signal}.luau, docs/{DECISIONS,GAME_DESIGN,ARCHITECTURE,API_CONTRACTS}.md, coordination/{TASKS_M1,BLOCKERS,HANDOFFS}.md · Breaking vs v0.1: `Time_SetSpeed`/`SetSpeed`/`speed` removed; `Time_Advance`/`Advance`/`AdvanceResult`/`AdvanceTime`/`FireSync` added. Affects: AI2 (W-001 rewritten), AI3 (G-003/G-004 acceptance changed), AI4 (U-004 Age Up button), AI5 (Q-001/Q-002 tests). Tests: none run; Luau not compiled · No saves exist, no migration needed.

---
**AI1 · A-001 rev3 · IN_REVIEW · 2026-12-20** · Creative Director: D-010 = player picks Age Up size (+1 month or +1 year); D-001, D-006, D-011, D-012 accepted. Contracts v0.2.1: `Time_Advance(months)` now takes one arg, which must be in `Constants.ADVANCE_STEPS` = {1, 12} (RemoteGuard `Is.Int(1,12)` + handler check → `BAD_ARGS`); `ADVANCE_BUTTON_MONTHS` removed. Affects: AI2 (W-001 arg handling), AI4 (U-004 two buttons), AI5 (Q-002 rejects other values). Tests: none run; Luau not compiled.
