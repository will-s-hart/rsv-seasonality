# Reports

Dated records:

- weekly steering reports;
- Torkel's handoff reports, which arrive with their branch;
- results worth keeping beyond a single PR.

Each report is a snapshot and can be out of date. The [plan](../notes/analysis-plan.md) and [decisions](../notes/decisions.md) are the authority. A "next action" in a report is not a task unless the plan lists it.

## Names

| Report | File name |
| --- | --- |
| Steering | `YYYY-MM-DD_steering_committee.md` |
| Torkel's handoff | `YYYY-MM-DD_torkel_<topic>.md`, on its `torkel/` branch |
| Result | `YYYY-MM-DD_<will or torkel>_<topic>.md`, in the PR that produces it |

Since the reset on 14 December 2026, Will's runs and review runs don't write report files. Their summaries live in PR descriptions, review comments and the scheduler's run results. Earlier files include per-run logs (`*_HHMM_will_codex.md`, `*_torkel_codex.md`) and many audit reports that are now [parked](../notes/analysis-plan.md#parked-work).

## Writing a report

Lead with the result. Keep it short, usually a page or less. Say whether the result is synthetic or empirical. Give the command that reproduces it, and a commit and input digest only where someone needs them to reproduce it.
