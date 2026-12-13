# Canadian reported positivity on matched reporting weeks

10 December 2026 · Starting GitHub main `cfe61ce190e65cdb6e74227ea90d04f04f583b02` · [Canadian comparator qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

From training to evaluation, pooled reported RSV positivity fell by 1.249 percentage points in Ontario and 1.506 points in Quebec. Changes in reported positivity within the administrative groups accounted for decreases of 1.489 and 2.461 points, respectively. Changes in the groups’ shares of provincial tests offset part of both decreases. The comparison uses the 196 training, 49 tuning and 96 evaluation Saturdays shared by both provincial totals and both fixed cohorts. [Matched native-week audit](2026-12-10_will_canada_paired_denominators.md) · [Contributor denominator audit](2026-12-10_will_canada_contributor_denominators.md)

| Province | Contrast | From positives / tests | To positives / tests | Pooled change (pp) | Test-share term (pp) | Within-group term (pp) |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Ontario | Training to tuning | 13,940 / 224,168 | 4,895 / 64,136 | +1.414 | −0.024 | +1.437 |
| Ontario | Training to evaluation | 13,940 / 224,168 | 5,557 / 111,819 | −1.249 | +0.240 | −1.489 |
| Ontario | Tuning to evaluation | 4,895 / 64,136 | 5,557 / 111,819 | −2.663 | +0.006 | −2.668 |
| Quebec | Training to tuning | 17,248 / 192,987 | 7,567 / 73,729 | +1.326 | +0.601 | +0.725 |
| Quebec | Training to evaluation | 17,248 / 192,987 | 15,323 / 206,200 | −1.506 | +0.955 | −2.461 |
| Quebec | Tuning to evaluation | 7,567 / 73,729 | 15,323 / 206,200 | −2.832 | +0.252 | −3.084 |

From training to evaluation, Ontario’s provincial remainder gained test share and contributed +1.096 points to the share term. C.P.H.L. Toronto’s reduced share contributed −0.257 points, and its lower reported positivity contributed another −0.634 points. In Quebec, Ouest du Québec’s increased share contributed +1.184 points, while Montréal–Laval’s decline contributed −0.850 points. These are components of the provincial change on the matched calendar.

## Calculation and replay

For each original province-week, subtract the tests and positives at the eight selected Ontario labels or four selected Quebec labels from the corresponding provincial totals. Pool counts by period after checking that the weekly remainder has at least as many tests as positives and neither count is negative. A group’s pooled positivity is its pooled positives divided by its pooled tests. Its test share is its pooled tests divided by the province’s pooled tests. For each pair of periods, multiply the change in share by the average of the two group positivities, and multiply the change in positivity by the average of the two test shares. The terms sum exactly to the change in pooled provincial positivity. Table entries use rounded percentage points.

Use the two pinned contributor receipts from the [paired denominator replay](2026-12-10_will_canada_paired_denominators.md#reproduce-the-receipt). The command verifies these receipts and all three committed provincial count-file digests.

```sh
python3 -B scripts/audit_canada_rvdss_positivity_decomposition.py \
  "$PHAC_EARLY_COHORTS" "$PHAC_CROSSWALK_PAIRS" \
  > results/canada-rvdss-positivity-decomposition.csv
```

The 48-row CSV stores the exact terms as fractions of one. Its SHA-256 is `72b6e3383beb67fad4eb56380941068487c6f2d5f0215f444a1cfd9bebf39d76`. Separate SQLite joins matched the positive and test totals and all 682 weekly remainders. An independent exact calculation averaged the two orders of changing shares and group positivities and matched every term. Altering either pinned contributor receipt caused rejection before output. Fixtures cover incompatible weekly remainders, a zero-test remainder week and the exact arithmetic identity.

The comparison describes the original reporting streams. Pooled positivities depend on the weeks and tests represented in each period. Assay mix, eligibility, care setting, referrals and the facilities contributing to each label or remainder may change over time. The arithmetic keeps those differences in the observed groups. Will can prioritize dated facility and assay records for Toronto, Montréal–Laval and Ouest du Québec and request patient-residence or referral margins before a geographic comparison. [Canadian qualification tracker](https://github.com/will-s-hart/rsv-seasonality/issues/107)
