# Scheduled runs

Each scheduled run loads [the common protocol](../.agents/skills/rsv-scheduled-run/SKILL.md) and its role skill. Load both from live `main`. The saved prompts supply three things:

- the repository and storage locations;
- which writes are authorised (merging, email);
- any recipients.

| Role | Skill | Scheduler | Typical cadence |
| --- | --- | --- | --- |
| Will's research | [`rsv-will-scheduled`](../.agents/skills/rsv-will-scheduled/SKILL.md) | Will | Five times a day, at least three hours apart |
| Review and maintain | [`rsv-pr-review`](../.agents/skills/rsv-pr-review/SKILL.md) | Will | Three times a day, between research runs |
| Weekly steering | [`rsv-steering-chair`](../.agents/skills/rsv-steering-chair/SKILL.md) | Will | Sundays |
| Torkel's research | [`rsv-torkel-scheduled`](../.agents/skills/rsv-torkel-scheduled/SKILL.md) | Torkel | Torkel's choice |

Each research run coordinates up to three parallel workers and works for 1–2 hours, aiming for several deliverables ([common protocol, section 2](../.agents/skills/rsv-scheduled-run/SKILL.md#2-time-queue-and-workers)). Review runs use the same workers to review in parallel. What a run does doesn't depend on its time slot. The exact times live in the schedulers, and the weekly steering report can recommend changes to them.

Shared rules are in [AGENTS.md](../AGENTS.md) and [WORKFLOWS.md](../WORKFLOWS.md). The order of work is in the [plan](analysis-plan.md#current-milestones).
