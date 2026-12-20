# Integration Status (owner: AI 1) — only AI 1 sets INTEGRATED
| System | Owner | Implemented | Tested (tier) | Integrated |
|---|---|---|---|---|
| Foundation (Rojo, shared, bootstrap, RemoteGuard) | AI1 | yes (draft) | no (unrun) | no |
| ProfileStore/Character/StateSync | AI3 | no | no | no |
| SaveService | AI3 | no | no | no |
| Economy/Employment | AI3 | no | no | no |
| Decisions | AI3 | no | no | no |
| Time | AI2 | no | no | no |
| World/City | AI2 | no | no | no |
| NPCs | AI2 | no | no | no |
| Interaction | AI2 | no | no | no |
| UI (foundation + 5 screens) | AI4 | no | no | no |
| QA runner/plan | AI5 | no | no | no |

## Integration plan
1. Wave 1 PRs → `integration` as each is COMPLETED; AI1 checks contract match + duplicate logic.
2. Replace mocks with real services in order: ProfileStore → Time → Character/Save → World/Npc/Interaction → Economy/Employment → Decisions → UI wiring.
3. After each step: AI5 pure/mock tests; human Studio smoke test (boot with no `[Boot] failed` warnings).
4. M1 candidate: Q-002/Q-003 clean, Q-004 human playtest pass → AI1 marks INTEGRATED → human merges `integration`→`main`.
