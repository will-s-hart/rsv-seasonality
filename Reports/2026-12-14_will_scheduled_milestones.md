# Scheduled research and integration review

14 December 2026 · Starting [main `762e09c`](https://github.com/will-s-hart/rsv-seasonality/commit/762e09ce0e4f2ec9de283d1503a60313036c6e19)

The [steering decision](2026-12-13_steering_committee.md) identifies the pilot freeze and original producing records as outstanding. The plan was 189,998 bytes and the decision section started at line 475. Its [current milestones](../notes/analysis-plan.md#current-milestones) now point directly to the release decisions, owners and evidence. Keep this view short as priorities change. Existing source and method records stay available.

## Evidence and limits

- The six open issues carried 275 comments. A sample of opening requests, first and latest replies and steering decisions showed the [retrospective cutoff](https://github.com/will-s-hart/rsv-seasonality/issues/34#issuecomment-7671813448) and [first panel choice](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792) alongside later archive and expansion questions. Review the accepted scope separately from follow-ups. The [release](https://github.com/will-s-hart/rsv-seasonality/issues/108) still requires freeze and score evidence.
- The [01:00](2026-12-14_0100_will_codex.md), [05:00](2026-12-14_0500_will_codex.md), [09:00](2026-12-14_0900_will_codex.md) and [13:00](2026-12-14_1300_will_codex.md) handoffs accounted for 12, 12, 14 and 14 Torkel tips. The 09:00 run opened two handoff PRs. The 01:00 and 13:00 inventories covered different numbers of records and neither found the original producer pins. Revisit when new records or a better search location arrive. These reports give no per-search cost.
- [Independent review of #375](https://github.com/will-s-hart/rsv-seasonality/pull/375#issuecomment-7688534932) found a precision failure despite green CI. Retain targeted checks, exact-commit review and independent reproduction.

## Trial and follow-up

For two weeks, shift one daily implementation slot to independent review. Use the existing weekly steering report to compare accepted criteria, issue outcomes, repeated unchanged requests, waiting time for review and any reopened defects. Check for missed handoffs. Report what is measurable. Run counts alone cannot establish token use. The scheduler owner applies and evaluates the timing change separately.

This change updates guidance only. No issue disposition, research decision or release status changed. Validation covered skill headers, local links and headings, workflow examples and the Julia package setup.
