# Reports

Dated records:

- weekly steering reports;
- Torkel's handoff reports, which arrive with their branch;
- results worth keeping beyond a single PR.

Each report is a snapshot and can be out of date. The current numbers are in [results](../notes/results.md); the [plan](../notes/analysis-plan.md), the milestone tracking issues and [decisions](../notes/decisions.md) are the authority. A "next action" in a report is not a task unless a tracking issue lists it.

## Names

| Report | File name |
| --- | --- |
| Steering | `YYYY-MM-DD_steering_committee.md` |
| Torkel's handoff | `YYYY-MM-DD_torkel_<topic>.md`, on its `torkel/` branch |
| Result | `YYYY-MM-DD_<will or torkel>_<topic>.md`, in the PR that produces it |

Since the reset on 14 December 2026, Will's runs and review runs don't write per-run report files; only a result worth keeping in full gets one. Their summaries live in PR descriptions, review comments and the scheduler's run results. Reports from before the reset, including per-run logs and audit reports, are at the [archive tag](../notes/archive.md).

## Writing a report

Lead with the result. Keep it short, usually a page or less. Say whether the result is synthetic or empirical. Give the command that reproduces it, and a commit and input digest only where someone needs them to reproduce it.
