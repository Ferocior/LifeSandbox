# Launching the agents (human)
Each agent starts a **fresh chat/session** with repo access. Paste the matching prompt. Agents don't share chats — the repo is the shared memory.

**Common prefix:** "You are AI <N> on the LifeSandbox project (repo: https://github.com/Ferocior/LifeSandbox). Read CLAUDE.md, then agents/<your file>, then your task in coordination/TASK_BOARD.md and TASKS_M1.md. Work on branch agent/<role>/<task-id> from `integration`. Complete ONE task, hand off via coordination/HANDOFFS.md, give the CLAUDE.md final report, and stop."

| Agent | Role file | First task |
|---|---|---|
| AI 2 | agents/AI_2_WORLD.md | W-001 (then W-002, W-003) |
| AI 3 | agents/AI_3_GAMEPLAY.md | G-001 (then G-003, G-004) |
| AI 4 | agents/AI_4_UI.md | U-001 |
| AI 5 | agents/AI_5_QA.md | Q-001 |
| AI 1 | agents/AI_1_ARCHITECT.md | A-002 after you approve the foundation |

Order: approve foundation → run AI 3 (G-001) and AI 2/4/5 in parallel → when handoffs appear, ask AI 1 to run a coordination cycle.
Note: if an agent has no GitHub access it must say so; then give it the files manually and paste its output back.
