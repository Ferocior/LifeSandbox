# Launching the agents (human)
Each agent starts in a **fresh chat** that has GitHub access to this repo. Paste the prompt for its task. Agents read only `CLAUDE.md` + their brief (about 2k tokens), so launch cost stays small.

| Agent | Task | Brief | Prompt |
|---|---|---|---|
| AI 3 | G-001 (first!) | `coordination/briefs/G-001.md` | role GAMEPLAY, branch `agent/gameplay/G-001` |
| AI 2 | W-001 | `coordination/briefs/W-001.md` | role WORLD, branch `agent/world/W-001` |
| AI 4 | U-001 | `coordination/briefs/U-001.md` | role UI, branch `agent/ui/U-001` |
| AI 5 | Q-001 | `coordination/briefs/Q-001.md` | role QA, branch `agent/qa/Q-001` |

**Prompt template** (fill `<N>`, `<role>`, `<TASK>`):
```
You are AI <N> on the LifeSandbox project (repo: https://github.com/Ferocior/LifeSandbox). Fetch ONLY these two files by exact path and read them: CLAUDE.md and coordination/briefs/<TASK>.md. Do not read anything else unless the brief names it. Do the task <TASK> on branch agent/<role>/<TASK> from `integration`, push in one commit, open a PR into `integration`, write coordination/handoffs/<TASK>.md, report in max 10 lines, and stop.
```

Briefs for later tasks are written by AI 1 when each step is released (see `coordination/BUILD_ORDER.md`). Do not launch a task that has no brief yet.
When handoffs appear (`coordination/handoffs/`), ask AI 1 to run a coordination cycle.
