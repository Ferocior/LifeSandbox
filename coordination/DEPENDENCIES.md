# Dependencies (owner: AI 1)

```mermaid
graph TD
  A001[A-001 Foundation] --> A002[A-002 Freeze contracts]
  A002 --> G001 & W001 & W002 & W003 & U001 & G003 & G004
  G001[G-001 ProfileStore/Character/Sync] --> G002[G-002 SaveService]
  W002[W-002 City/World] --> W004[W-004 Interaction]
  U001[U-001 UI foundation] --> U002 & U003 & U004 & U005 & U006
  W001[W-001 Time] -.signals.-> G003[G-003 Econ/Employment]
  W001 -.signals.-> G004[G-004 Decisions]
  G001 -.API.-> W001 & W003 & G003 & G004
  W004 -.API.-> U005[U-005]
  G002 --> Q003[Q-003 Save tests]
  W002 & W004 & G001 & G002 & G003 & G004 --> Q002[Q-002 Security audit]
  G001 & G002 & G003 & G004 & W001 & W002 & W003 & W004 & U002 & U003 & U004 & U005 & U006 --> A003[A-003 Integration]
  Q002 & Q003 & A003 --> Q004[Q-004 E2E sign-off] --> INT[INTEGRATED M1]
```
Solid = needs real implementation (or approved mock to start). Dashed = runtime dependency satisfied by approved contract + mock during development.
**Critical path:** A-002 → G-001 → G-002 → A-003 → Q-004. Secondary: W-002 → W-004 → U-005.
No circular dependencies: Time/World/Npc depend on ProfileStore API only; Gameplay depends on Time signals + World/Npc APIs; UI depends on remotes/events only.
