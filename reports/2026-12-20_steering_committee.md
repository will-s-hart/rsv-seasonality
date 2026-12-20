# RSV seasonality steering committee

20 December 2026, Europe/London · Weekly meeting · Opening main `f192918` · Previous report: [13 December](2026-12-13_steering_committee.md)

**Summary.** The 14 December reset worked for three days. M1–M3 met their *done when* items between 14 and 17 December, and source, vintage and provenance audits stopped entirely. Since 17 December no agent work has ticked a *done when* item. The path to a held-out result now waits only on people: merging the jointly approved freeze proposal [#411](https://github.com/will-s-hart/rsv-seasonality/pull/411), recording the fit pins and tagging the freeze. While M4 waited on those steps, research runs produced 62 merged and 16 open M4 sensitivity PRs on the 2017 tuning year. The committee parked that work, cut the queue from 24 open PRs to 4, closed M1–M3, and fixed the guidance that produced the spiral.

## 1. Metrics

Since the 13 December report. Last week's values cover 6–12 December, computed at this meeting because that report had no metrics pack.

| Metric | This week | Last week |
| --- | --- | --- |
| *Done when* items ticked | **11 of 17** (M1 4/4, M2 2/2, M3 4/4, M4 1/3, M5 0/4) | 0 (checklists began at the reset) |
| Result PRs merged | **64** | 0 |
| Merged PRs by milestone | 165 in total. 65 pre-reset on 13–14 Dec, all off-plan audits. 100 post-reset: M1 2, M2 4, M3 10, **M4 62**, M5 11, guidance and reset infrastructure 11 | 260, all off-plan |
| Closed without merging | 19 (reset clean-up, plus one superseded handoff); **20 more closed at this meeting** | 0 |
| Review queue (open, non-draft) | **24**, median age 1.6 days, maximum 5.6 days (#411); 18 of the 24 were M4. **4** after the meeting | about 17, median 0.5 days |
| Waiting on people | See section 6: the #411 merge (4 days), fit pins (3 days), cross-country rules (3 days), three Proposed entries (5 days) | — |
| Deliverables per research run | 27 runs, 99 PRs or handoffs, median **4** per run. Will's runs rose from 2 to 10; Torkel's gave 1–2 each | — (`Run:` lines began at the reset) |

**Trial assessment.**

- **Milestone progress.** It was strong to 17 December and nil since.
- **Deliverables per run.** They rose, but the rise measures throughput on work off the critical path.
- **The queue.** It was short-lived (median 1.6 days), but it built stacks up to eight PRs deep on unmerged bases.
- **Audit drift.** Audit drift did not return. Verification drift did, in a new form:
  - replays that reproduced merged numbers "to numerical precision" (#515, #435);
  - M5 integrity tooling: [#507](https://github.com/will-s-hart/rsv-seasonality/pull/507), [#521](https://github.com/will-s-hart/rsv-seasonality/pull/521);
  - reviews that tested beyond the claim, such as replays on two Julia versions and threaded BigFloat tests.

## 2. Progress

- **M1 closed** ([#423](https://github.com/will-s-hart/rsv-seasonality/issues/423)): the pipeline (#402) and the #212 reproduction (#418).
- **M2 closed** ([#424](https://github.com/will-s-hart/rsv-seasonality/issues/424)): the comparator report (#410) and the neural setting (#417).
- **M3 closed** ([#425](https://github.com/will-s-hart/rsv-seasonality/issues/425)): nulls, the positive control and country-mixed recovery (#413, #415, #416), plus the promotion rule (#436).
- **M4** ([#108](https://github.com/will-s-hart/rsv-seasonality/issues/108)):
  - the frozen configurations are staged (#437, 38 files);
  - configured training and tuning reproduce exactly (#432);
  - Will recorded joint approval of #411 at `b04ea3b` on 16 December.
- **M5** ([#426](https://github.com/will-s-hart/rsv-seasonality/issues/426)): producers, calibration, the scorer and the independent recomputation are on `main`. 11 M5 PRs merged, most recently #518–#520.

## 3. Not progress

M4 has 78 PRs analysing the sensitivity of the 2017 ranking: dispersion anchors, harmonic pins and starts, seasonal-profile weather, block omissions, reporting delays, transfer variants and synthetic nulls. None ticks a *done when* item. Daily M4 merges ran 2, 4, 7, 20 and 25.

Some of these results matter for interpretation, and are now summarised once in [results](../notes/results.md#m4-pilot-freeze):

- much of linear weather's 2017 gain survives on repeated seasonal weather (#477, #479);
- Hokkaido, Okinawa and the US rankings reverse under common dispersion, block omission or alternate harmonic endpoints (#451, #446, #499, #506).

One tuning year can't settle these questions, and more looks at 2017 add forking paths. Torkel's runs started new scope with six handoffs waiting, and Will's runs built empirical follow-ups to each handoff.

**Cause.** The guidance asked for this. The common protocol counted any "sensitivity run" as queue work, and Will's skill called a short run a failure. A milestone that waits only on people therefore never left the queue empty.

**Change.** The steering PR stops it:

- an M4 stop point and a new parked line;
- the "Ending early" fix and a cap of two stacked PRs;
- named preparation: M5 scoring after the tag, and M6 work on the saved fits;
- Torkel's queue pointed at #443 and the M5 producers, with a hard limit of three waiting branches;
- proportionate review.

## 4. Decisions

The committee members were agent roles (Opus): Will's representative, Torkel's representative, an independent scientific supervisor and a delivery critic. A decision needed 3 of 4 votes, including the supervisor's.

| Motion | Vote | Applied |
| --- | --- | --- |
| A. Merge #411 at its approved head | 4–0 | **Not applied.** This run is authorised to merge only its own steering PR, so the merge goes to Will |
| B. Retarget [#447](https://github.com/will-s-hart/rsv-seasonality/pull/447) to `main` and merge it (a Proposed entry; default: cross-country folds unavailable) | 4–0 | Not applied, for the same reason; for Will after #411 |
| C. Merge [#482](https://github.com/will-s-hart/rsv-seasonality/pull/482) (CI speed-up) | 4–0 | Not applied, for the same reason; for Will |
| D. Close M1–M3 tracking issues | 4–0 | Done. The GitHub milestones are left for Will |
| E. Park pre-freeze 2017 sensitivity work: plan stop point and parked line; close #466, #469, #475, #478, #487, #522–#529, and Torkel's #444, #450, #471, #483, #513; keep #443 | 4–0 | Done, with branches kept and the `parked` label |
| F. Close #507 and #521 as parked scoring tooling | 3–0, Torkel's representative abstaining | Done |
| G1–G5. Guidance: ending early, stack cap, Will's and Torkel's queues, proportionate review, trivial fixes on `torkel/` branches | 4–0 each | In this PR |
| H. Curate the M4 results section and move the synthetic nulls to M3, with no new claims | 4–0 | In this PR |

The review role will open and close a PR for `torkel/2026-12-20-m4-weather-lag-reporting-delay` as parked. This run isn't authorised to open it.

### Recommendations for Will

R1–R5 are recommendations and need his decision; R1–R3 are joint with Torkel.

- **R1. Pins and tag this week** (4–0). Record the fit pins in #108 using a rule based only on training data. The default is the approved recipe's selected endpoints: the ten #437 candidates ([#443](https://github.com/will-s-hart/rsv-seasonality/pull/443)).
  - Keep the lower-cap warm start and the Japan-donor continuation as reported sensitivities.
  - Make no change to the recipe before the tag.
  - Record why the recipe endpoint is kept, given that a feasible harmonic fit reached 4.72 more training log units.
  - Then tag `configs/frozen/`.
- **R2. A one-paragraph freeze addendum, agreed with the pins and not delaying the tag** (4–0). State:
  - the primary held-out estimand: the per-location paired log-score difference, linear minus harmonics, in the temporal fold, per season and in total;
  - how the 6.14-per-52-weeks benchmark applies to about 104 weeks;
  - which pattern across locations counts as support.
- **R3. Pre-registered descriptive secondary scores from the same tag** (3–1). These are:
  - linear weather refitted on the 2013–2016 mean seasonal weather, which separates weather variation from seasonal shape;
  - the four-unit shared neural model;
  - scores at common dispersion.

  The delivery critic voted against unless R3 is limited to the first and third, and only if they are ready by the tag. Torkel's representative noted that the neural model needs a frozen configuration and Torkel's optimiser sign-off.
- **R4. Decide #447** (4–0). Either accept the default, in which case the pilot makes no claim about transfer between countries, or specify a calibrated cross-country observation rule before the tag.
- **R5. Cadence** (4–0). Cut Will's research runs from five a day to one until the tag, then restore five a day for M5.

## 5. Priorities for next week

1. **Freeze.** *Will, with Torkel:* merge #411 and #447, record the pins, and tag (R1, R2, R4). *Done when:* M4 items 1 and 2.
2. **Temporal hold-out.** *Torkel's run* produces the blind distributions, *Will's run* scores them, and the *review role* recomputes them. *Done when:* M5 item 1 is ticked, ideally before the 27 December meeting.
3. **#443 merged.** *Torkel's agents* fix the citation and rebase. Until the tag, research runs do only #443 feedback and M6 preparation on saved fits. *Done when:* #443 is merged, giving the optimiser review behind M4 item 2.

## 6. Waiting on people

| Question | Owner | Default | Waiting |
| --- | --- | --- | --- |
| Merge #411 (approved at `b04ea3b`, review: Merge, CI green) | Will | — | 4 days |
| Fit pins for the ten #437 fits (asked on #411, 17 Dec) | Will and Torkel | The ten #437 candidates (#443) | 3 days |
| Cross-country observation rules (#447) | Will and Torkel | Unavailable in both directions | 3 days |
| Optimiser questions (lower-cap warm start, qualified endpoints, Japan-donor continuation; #411 comments) | Torkel | #443: no change to the recipe before the tag | 3–4 days |
| Proposed: M3 promotion rule, M2 neural setting, fitting-code module | Will and Torkel; Torkel | As written in decisions | 5 days |
| Merge #482 (CI speed-up) | Will | — | 2 days |

## 7. Process and schedule

- Adopt R5. Five research runs a day while the critical path waits on people produced the spiral.
- Let the weekly meeting merge guidance PRs that the committee votes through and that have owner approval or a Merge review. This week A–C could not be applied.
- The Wednesday drift check should confirm that no new 2017 analyses have appeared, and check the tag status.
- The review role should reconcile the PR lists in #108 and #426 with today's closures. This run did not edit tracking-issue bodies.
