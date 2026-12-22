# Task Board (owner: AI 1 — only AI 1 edits statuses beyond own tasks' IN_PROGRESS/IN_REVIEW/COMPLETED)
Full specs: `coordination/TASKS_M1.md`. **Build order and world-ready rules: `coordination/BUILD_ORDER.md`.** Update: 2026-12-20.

| Step | ID | Title | Agent | Pri | Status | Depends on |
|---|---|---|---|---|---|---|
| 0 | A-001 | Repository foundation | AI1 | P0 | IN_REVIEW (Creative Director) | — |
| 0 | A-002 | Freeze M1 contracts after review | AI1 | P0 | TODO | A-001 approved |
| 1 | G-001 | ProfileStore + CharacterService + StateSync | AI3 | P0 | COMPLETED | A-002 (may start on draft) |
| 1 | W-001 | TimeService | AI2 | P0 | READY (mock ProfileStore) | — |
| 1 | U-001 | UI foundation (Theme, Screen/State/Notification/Camera controllers, mocks) | AI4 | P0 | READY | — |
| 1 | Q-001 | Test runner + QA plan + shared-module tests | AI5 | P0 | READY | — |
| 2 | U-002 | Main menu + slot screen | AI4 | P1 | TODO | U-001 |
| 2 | U-003 | Character creation screen | AI4 | P1 | TODO | U-001 |
| 2 | U-004 | HUD, Age Up buttons, notifications | AI4 | P1 | TODO | U-001 |
| 3 | G-002 | SaveService | AI3 | P0 | TODO | G-001 |
| 3 | Q-003 | Save/load integrity tests | AI5 | P1 | TODO | G-002 |
| 4 | W-002 | CityData + CityBuilder + WorldService | AI2 | P0 | READY (D-001 accepted) | — |
| 4 | W-003 | NpcService + NPC data | AI2 | P1 | READY (mocks) | — |
| 4 | W-004 | InteractionService + default providers | AI2 | P1 | TODO | W-002 |
| 4 | U-005 | Interaction menu, dialogue, job board | AI4 | P1 | TODO | U-001 |
| 5 | G-003 | EconomyService + EmploymentService + data | AI3 | P1 | READY (mocks) | — |
| 5 | G-004 | DecisionService + EffectRunner + starter decisions | AI3 | P1 | READY (mocks) | — |
| 5 | U-006 | Decision modal | AI4 | P1 | TODO | U-001 |
| 6 | Q-002 | Remote/security audit | AI5 | P1 | TODO | W-002,W-004,G-001..G-004 handoffs |
| 6 | A-003 | M1 integration pass | AI1 | P0 | TODO | all G/W/U, Q-003 |
| 6 | Q-004 | M1 end-to-end playtest checklist & sign-off | AI5 | P0 | TODO | A-003 candidate build |

Start now (step 1, in parallel): G-001, W-001, U-001, Q-001. Others in steps 2–5 may start early only against approved mocks; the order in BUILD_ORDER is the priority order. Every task follows the world-ready rules in BUILD_ORDER §2.
