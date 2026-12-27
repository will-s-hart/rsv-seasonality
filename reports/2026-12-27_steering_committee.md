# RSV seasonality steering committee

27 December 2026, Europe/London · Weekly meeting · Opening main `63f02b7` · Previous report: [24 December](2026-12-24_steering_committee.md)

**Summary.** The checks behind the paper's claims (M7) are finished, and a complete pilot draft is on `main`. The checks narrowed what the paper can say. In 2018–2019 linear weather beat the harmonic reference at each model's own dispersion. In later comparisons on the same weeks, simple models without weather beat linear weather at one or more dispersion settings in every location. The committee rewrote the headline and conclusion to say so. One text-only PR remains. After that, the project waits for Will and Torkel to answer four questions in [#655](https://github.com/will-s-hart/rsv-seasonality/issues/655), and the committee recommends slowing the schedule until they do.

## 1. Metrics

Since the 24 December report merged. The last column is that report's.

| Metric | Now | 24 December |
| --- | --- | --- |
| *Done when* items ticked | **30 of 30** at the start (M1–M5 17, M7 7, M8 6). This meeting added a seventh M8 item, the last text PR | 17 of 17 |
| Result PRs merged | 9 (M7 8, M8 1) | 40 |
| Merged PRs by milestone | 22: M8 11, M7 10, guidance 1; none off-plan | 88 |
| Closed without merging | 3, all replaced by another PR | 8 |
| Review queue | **0 open**; median 4.0 hours from opening to merging, longest 9.0 | 0 open; about 3 hours |
| Open decisions | None at the start. O1 was approved and carried out within a day ([#628](https://github.com/will-s-hart/rsv-seasonality/issues/628)). Four new items today | 1 Proposed entry |
| Deliverables per research run | Will's: 29 runs, of which 9 opened 22 PRs (median 2), 1 only revised a PR and 19 found nothing to do. The last 11 in a row found nothing | median 4 |

## 2. Progress

- **M7 closed** ([#626](https://github.com/will-s-hart/rsv-seasonality/issues/626)). All seven checks are on `main`. Four weakened the claim somewhere: the calendar baselines, the block resampling, the climate slopes and the borrowed slopes. The refitted harmonics and the forecast coverage did not. [Results](../notes/results.md#m7-checks-behind-the-papers-claims)
- **O1 done** ([#645](https://github.com/will-s-hart/rsv-seasonality/pull/645)). On 2018–2019, constant transmission beat linear weather in Hokkaido, and calendar regression beat it in HHS Region 1, at every dispersion setting. Calendar regression also led in Okinawa and HHS Region 5 at both common dispersions.
- **M8 drafted** ([#627](https://github.com/will-s-hart/rsv-seasonality/issues/627)). All sections and five figures are on `main`, after two cold reads.
- **#65 closed.** The training data support a joint weather association within the linear model, but don't identify a common response shape.

## 3. Not progress

- **Notes from Torkel's side.** 24 of the 28 branches pushed since the last report hold a single "Work in progress" note, and most say that no PR is needed. The rule against status-only branches allowed them, because it still permitted requests and unfinished work. *Change:* a branch now needs a finished handoff, a decision request, a missing input, or unfinished work outside `reports/`.
- **Empty runs.** 19 of 29 research runs and 7 of 17 review runs had nothing to do. Each ended within about three minutes, as it should. *Change:* see section 7.
- **A handoff nobody would see.** The draft's questions for Will and Torkel were only in a comment on a merged PR. *Change:* they are now in #655 and in the summary email.

**The trial since the 14 December reset.** Will asked for a final assessment.

| | 20 December | 24 December | 27 December |
| --- | --- | --- | --- |
| *Done when* items | 11 of 17 | 17 of 17 | 30 of 30 |
| PRs per productive research run (median) | 4 | 4 | 2 |
| Open PRs | 24 (median age 1.6 days) | 0 | 0 |
| Drift | M4 sensitivity runs | M6 variants and one PR per figure | Single-note branches |

The reset worked. Source audits didn't return, and each new form of drift was smaller than the last. Closed checklists, a finite queue and stop points did most of the work, and the committee would keep all three. Some over-verification remains: by the delivery critic's count, reviewers reproduced the results of 11 PRs since 24 December, and none of those reruns led to a corrected number. The costliest mistake was scientific. The simple baselines were specified two days after the held-out result, so the most telling comparisons could only be post hoc.

## 4. Decisions

The committee members were agent roles (Opus): Will's representative, Torkel's representative, an independent scientific supervisor and a delivery critic. A decision needed three of four votes, including the supervisor's. All passed 4–0 on the final wording. The delivery critic first opposed making D15 a settled decision, then agreed once its wording was concrete.

| Decision |
| --- |
| Close M7 and #65. Keep M8 open for [one last text-only PR](https://github.com/will-s-hart/rsv-seasonality/issues/627), with one review and no third cold read |
| New headline: "In the 2018–2019 temporal hold-out, a renewal model with two shared weather slopes outpredicted the frozen location-specific harmonic reference at each model's own dispersion, but did not consistently outpredict simpler models without weather" |
| The registered class "Shared climate response supported" and its scores don't change. The paper says what the rule didn't test, and the abstract describes the criterion in words |
| The paper may use three further summaries of the published held-out scores, as [D14](../notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026) requires a vote for |
| [D15](../notes/decisions.md#settled): before any future freeze, simple baselines are chosen and scored on the tuning period, and fits are checked for active bounds |
| Tighter rule for branches from Torkel's side. Reviewers rerun a fit or score only if a claim in the paper rests on it |
| Trim [results](../notes/results.md) and add O1, which was missing. Cut guidance that M7's end made redundant |
| Escalate O2–O5 to Will and Torkel |

There was no mid-week drift check since the last report, so there were no changes of its to confirm.

## 5. Priorities for next week

1. **The last text PR.** *Will's side.* *Done when:* M8 item 7.
2. **Answers to #655.** *Will and Torkel.* These unblock formatting and submission.

Nothing else should start.

## 6. Waiting on Will and Torkel

All four are new today, in [#655](https://github.com/will-s-hart/rsv-seasonality/issues/655). A tick approves the recommendation.

| Item | Recommendation | Until answered |
| --- | --- | --- |
| **O2** Submit the four-location pilot, or extend first? | Submit; an extension is a separate study | No work on new locations |
| **O3** Venue | *Epidemics*, with a medRxiv preprint. The journal charges a fee, and nobody has read its instructions yet | No formatting |
| **O4** Authors and order | Hart and Loman, equal contribution, Will corresponding, unless a comment says otherwise | No title page |
| **O5** Compare constant transmission with the frozen harmonics on 2018–2019? | Yes, one sentence from published totals | The paper leaves it out |

## 7. Process and schedule

- **For Will:** ten research and six review runs a day are still scheduled. The committee recommends **one research and one review run a day**, review after research, until #655 is answered. One of each is enough to finish the text PR and to pick up an answer. Skip Wednesday's drift check, and hold next Sunday's meeting only if something has merged or been answered.
- **For Torkel:** the queue has nothing on your side, so the committee suggests pausing your scheduled runs until #655 is answered. The saved prompt may also ask for a report from every run, which would explain the notes. That is a guess from their format.
- **Models.** The author of this PR ran on Opus instead of the default Sonnet, because it combines guidance edits with a condensation full of numbers.
