# Task Board (owner: AI 1 — only AI 1 edits statuses beyond own tasks' IN_PROGRESS/IN_REVIEW/COMPLETED)
Full specs: `coordination/TASKS_M1.md`. Update: 2026-12-20.

| ID | Title | Agent | Pri | Status | Depends on |
|---|---|---|---|---|---|
| A-001 | Repository foundation | AI1 | P0 | IN_REVIEW (Creative Director) | — |
| A-002 | Freeze M1 contracts after review | AI1 | P0 | TODO | A-001 approved |
| A-003 | M1 integration pass | AI1 | P0 | TODO | all G/W/U, Q-003 |
| G-001 | ProfileStore + CharacterService + StateSync | AI3 | P0 | READY | A-002 (may start on draft) |
| W-001 | TimeService | AI2 | P0 | READY (mock ProfileStore) | — |
| W-002 | CityData + CityBuilder + WorldService | AI2 | P0 | READY (D-001 default) | — |
| W-003 | NpcService + NPC data | AI2 | P1 | READY (mocks) | — |
| W-004 | InteractionService + default providers | AI2 | P1 | TODO | W-002 |
| G-002 | SaveService | AI3 | P0 | TODO | G-001 |
| G-003 | EconomyService + EmploymentService + data | AI3 | P1 | READY (mocks) | — |
| G-004 | DecisionService + EffectRunner + starter decisions | AI3 | P1 | READY (mocks) | — |
| U-001 | UI foundation (Theme, Screen/State/Notification/Camera controllers, mocks) | AI4 | P0 | READY | — |
| U-002 | Main menu + slot screen | AI4 | P1 | TODO | U-001 |
| U-003 | Character creation screen | AI4 | P1 | TODO | U-001 |
| U-004 | HUD, time controls, notifications | AI4 | P1 | TODO | U-001 |
| U-005 | Interaction menu, dialogue, job board | AI4 | P1 | TODO | U-001 |
| U-006 | Decision modal | AI4 | P1 | TODO | U-001 |
| Q-001 | Test runner + QA plan + shared-module tests | AI5 | P0 | READY | — |
| Q-002 | Remote/security audit | AI5 | P1 | TODO | W-002,W-004,G-001..G-004 handoffs |
| Q-003 | Save/load integrity tests | AI5 | P1 | TODO | G-002 |
| Q-004 | M1 end-to-end playtest checklist & sign-off | AI5 | P0 | TODO | A-003 candidate build |

Parallel wave 1 (start now): G-001, G-003, G-004, W-001, W-002, W-003, U-001, Q-001.
Wave 2: W-004, G-002, U-002..U-006. Wave 3: Q-002, Q-003, A-003, Q-004.
