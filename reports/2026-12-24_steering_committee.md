# RSV seasonality steering committee

24 December 2026, Europe/London · Extra meeting in weekly mode · Opening main `fc6da43` · Previous report: [20 December](2026-12-20_steering_committee.md) · Next meeting: Sunday 27 December

**Summary.** The held-out result is in: linear weather outscored the harmonic reference at all four locations in 2018–2019, which meets the registered rule for support. M1–M6 are finished. At this meeting the committee found that the harmonic reference in both US regions sits on a limit of the fit, so the paper needs a few checks before it can say how much the result reflects climate. Two milestones follow: [M7, checks behind the paper's claims](../notes/analysis-plan.md#m7-checks-behind-the-papers-claims), and [M8, the manuscript draft](../notes/analysis-plan.md#m8-pilot-manuscript-draft). They hold about 18 PRs of worthwhile work, which doesn't fill ten research runs a day, so the committee recommends four. One question goes to Will and Torkel.

## 1. Metrics

Since the 20 December report merged. The last column is that report's.

| Metric | Now | 20 December |
| --- | --- | --- |
| *Done when* items ticked, M1–M5 | **17 of 17** | 11 of 17 |
| M6 deliverables ticked | **4 of 4** | 0 |
| Result PRs merged | 40 (M6 34, M5 5, M4 1) | 64 |
| Merged PRs by milestone | 88: M6 69, M5 10, M4 1, guidance 8; none off-plan | 165 |
| Closed without merging | 8, all superseded or parked | 19, plus 20 at the meeting |
| Review queue | **0 open**; about 3 hours from opening to merging (median) | 24, then 4 after the meeting |
| Open decisions | 1 Proposed entry (9 days), decided today; no `needs-decision` or `owner-decision` items | 3 Proposed entries |
| Deliverables per research run | Will's: median 4 over the 19 runs that opened a PR. Today's 10:00, 11:00 and 14:00 runs found nothing to do | median 4 |

## 2. Progress

- **M5 closed** ([#426](https://github.com/will-s-hart/rsv-seasonality/issues/426)). The [frozen evaluation](2026-12-22_will_m5_held_out_evaluation.md) is on `main` and its scores were independently recomputed ([#600](https://github.com/will-s-hart/rsv-seasonality/pull/600)).
- **M6 closed** ([#427](https://github.com/will-s-hart/rsv-seasonality/issues/427)): response surfaces, country contrasts, the timing scenario ([#619](https://github.com/will-s-hart/rsv-seasonality/pull/619)), the rainfall comparison ([#622](https://github.com/will-s-hart/rsv-seasonality/pull/622)) and the figure set ([#616](https://github.com/will-s-hart/rsv-seasonality/pull/616)).

**What the committee found in the committed fits.** The registered class and scores stand, because the freeze fixed the recipe. [Details](../notes/pilot/pilot-manuscript-checks.md#why-these-checks)

- In the pinned temporal harmonic fit, both US regions sit on the lowest reproduction number the fit allows (1.05), and the training data favour a lower one. The convergence test can't detect this.
- Three of the four geographic harmonic fits missed a better solution, by 14.5 to 26.2 training log units.
- The harmonics fit training 278.9 log units better than linear weather and predict worse, so a referee will ask whether linear weather beat an overfitted baseline. No simple calendar baseline has been scored.
- The shared humidity slope changes sign when Okinawa is left out.

The committee doesn't know which way the bound moves the result. The held-out leads of +139 and +162 in the US regions are probably too large to reverse. The leads there at common dispersion (+5 to +67) might not be.

## 3. Not progress

- **M6 variants.** By the delivery critic's count, 39 of the 69 M6 PRs were country-contrast or response-shape variants that the figure note doesn't cite. *Change:* M7 is a closed list, and adding to it needs a vote.
- **One PR per figure.** About 25 M6 PRs were draft figures. *Change:* the manuscript uses the figures already on `main`.
- **Status-only branches.** Torkel's side pushed ten branches today that only report that no work was left. *Change:* with nothing to hand off, push nothing.
- **Guidance that asked for volume.** The run protocol wanted 1–2 hours and 3–8 deliverables from every run. *Change:* a run takes the next items in the plan's [queue](../notes/analysis-plan.md#queue) and stops when none is unblocked.

## 4. Decisions

The committee members were agent roles (Opus): Will's representative, Torkel's representative, an independent scientific supervisor and a delivery critic. A decision needed 3 of 4 votes, including the supervisor's.

| Decision | Vote |
| --- | --- |
| Close M6. Keep the drift checks' changes (#593, #620): D12, D13, the timing scenario on Will's side, replacement branches and short queues. The M6 stop point ends | 4–0 |
| Open M7 and M8, in parallel, each with a *done when* list | 4–0 |
| M7's checks C1–C5 and C7, and a conditional rainfall follow-up | 4–0 |
| M7's check C6, whether one country's slopes help predict the other on 2017 | 3–1 (the delivery critic would leave it out) |
| Headline wording for the paper, in the plan's M8 | 4–0 |
| [D14](../notes/decisions.md#use-of-20182019-outcomes-after-m5-24-december-2026): 2018–2019 outcomes only for two named checks and the manuscript. This replaces the 23 December limit | 4–0 |
| Escalate O1 (section 6) | 4–0 |
| Reject the Proposed fitting-code module for the pilot: it blocks nothing, and it would move code behind pinned results. Reconsider if the pilot is extended | 4–0 |
| Make the parked lines on contrast, 2017 and synthetic work last beyond this meeting | 4–0 |
| Guidance changes, and condensing the M6 results | 4–0 |
| Raise extension to new locations now | 0–4: raise it with the draft |

## 5. Priorities until Sunday

1. **The harmonic reference and calendar baselines.** *Will's side.* *Done when:* M7 items C1 and C2. Everything the paper says about its main result depends on these.
2. **The outline, then the sections that don't wait for checks.** *Will's side,* with the methods section from *Torkel's side*. *Done when:* M8 items 1 and 2, in part.
3. **Uncertainty and slopes.** *Will's side* (C3, C4 and the C5 region) and *Torkel's side* (the C5 table).

## 6. Waiting on Will and Torkel

| Item | Default until answered | Waiting |
| --- | --- | --- |
| **O1** ([#628](https://github.com/will-s-hart/rsv-seasonality/issues/628)): may the refitted harmonics and the calendar baselines be scored once on 2018–2019? Steering recommends yes, on fixed terms | The paper reports them on 2017 only. Nothing else waits | New today |

Venue, authorship and extension to new locations will come with the draft.

## 7. Process and schedule

- **Slow the schedule.** The queue holds about 18 PRs, and 11 of them wait for another to merge. The committee recommends **four research and three review runs a day** until Sunday: for example, research at 04:00, 11:00, 16:00 and 21:00 and review at 08:00, 13:00 and 20:00. After Sunday, two of each until the draft is complete, then pause research until Will and Torkel respond. If the schedule stays as it is, extra runs will end quickly with nothing to do, and that is correct.
- **Torkel's side** has three items, all possible from committed files. One run a day is enough, which is Torkel's to set.
- **Models.** The PR's author ran on Opus instead of the default Sonnet, because the change combines guidance edits with a condensation full of numbers.
- **For Sunday:** check that C1 and C2 have merged, read any check that weakened the claim, and look for duplicated work, now that runs can start two hours apart.
