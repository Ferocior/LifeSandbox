# Launching the agents (human)
Each agent starts a **fresh chat/session** with repo access. Paste the matching prompt. Agents don't share chats — the repo is the shared memory. You can run several sessions of the same agent on different tasks at the same time when the tasks touch different files.

**Common prefix:** "You are AI <N> on the LifeSandbox project (repo: https://github.com/Ferocior/LifeSandbox). Read CLAUDE.md, then agents/<your file>, then coordination/BUILD_ORDER.md, then your task in coordination/TASK_BOARD.md and TASKS_M1.md. Work on branch agent/<role>/<task-id> from `integration`. Complete ONE task, hand off via coordination/HANDOFFS.md, give the CLAUDE.md final report, and stop."

| Agent | Role file | Task order (BUILD_ORDER) |
|---|---|---|
| AI 3 | agents/AI_3_GAMEPLAY.md | **G-001 first**, then G-002, G-003, G-004 |
| AI 2 | agents/AI_2_WORLD.md | W-001, then W-002, W-003, W-004 |
| AI 4 | agents/AI_4_UI.md | U-001, then U-002 … U-006 |
| AI 5 | agents/AI_5_QA.md | Q-001, then Q-003, Q-002, Q-004 |
| AI 1 | agents/AI_1_ARCHITECT.md | A-002 (contract freeze), then coordination cycles |

Start now, in parallel: G-001 (AI 3), W-001 (AI 2), U-001 (AI 4), Q-001 (AI 5). When their handoffs appear, ask AI 1 to run a coordination cycle, then start the next step.
Note: if an agent has no GitHub access it must say so; then give it the files manually and paste its output back.
