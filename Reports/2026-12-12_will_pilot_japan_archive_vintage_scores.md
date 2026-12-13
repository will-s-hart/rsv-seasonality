# Recheck the pilot equality penalty with archived Japan reports

12 December 2026 · [Starting main `5e8472664e8cac8771142b41857ddfa235b858e6`](https://github.com/will-s-hart/rsv-seasonality/commit/5e8472664e8cac8771142b41857ddfa235b858e6) · [Training profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Using archived preliminary counts and the site exposures from those same releases narrows the difference between the two PCR laws’ country-equality penalties by about **2.50 training log units** under each opening-history bound. The best of the six saved country coordinates remains index 4 under every comparison. The replay uses both four-location receiving runs and refits only the two Japan reporting multipliers on their fixed trajectories. [Original receiving scores](2026-12-10_will_pilot_joint_training_scores.md) · [Prior final-site offset](2026-12-11_will_japan_site_offset_score_sensitivity.md)

## Archived and final training observations

Match the 207 complete native training intervals per prefecture. Derive the archived pediatric site denominator from the common integer compatible with the published non-RSV pediatric reports and their rounded rates. All 414 bounds give one compatible integer. Each offset divides the week’s site count by its own prefecture and vintage’s mean site count across the same 207 weeks. [Paired vintage source audit](2026-12-06_will_japan_paired_reporting_vintages.md) · [Preliminary archive ledger](../data/japan-idwr-preliminary-2013-2019.csv)

| Prefecture | Final / archived notifications | Native weeks with a changed count | Final / archived site-weeks |
| --- | ---: | ---: | ---: |
| Hokkaido | 23,173 / 22,850 | 62 | 29,519 / 29,518 |
| Okinawa | 6,401 / 6,375 | 13 | 7,035 / 7,033 |

The archived page lists 10 January 2017 for 2016 W51, after the 31 December training cutoff. Hokkaido’s archived count there is eight below the final count with the same site denominator. The replay keeps that complete week under both vintages. A historical as-of comparison requires an agreed availability rule and dated surveillance and predictor releases. [Historical cutoff issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

## Equality penalty on saved trajectories

For each law, subtract the score at exact country equality from the maximum over the six saved coordinates. All columns use shape 15 and one refitted Japan reporting level per prefecture within the saved reporting bounds. The US contributions, climate weights, susceptibility and opening states are fixed at each receiving fit. The archived-count column uses constant exposure to isolate the count substitution.

| Opening bound | US PCR law | Final with constant exposure | Final with matched site offset | Archived with constant exposure | Archived with matched site offset |
| --- | --- | ---: | ---: | ---: | ---: |
| 0.020 | Binomial | 278.049 | 279.027 | 276.626 | 277.626 |
| 0.020 | Beta-binomial | 128.064 | 128.635 | 129.122 | 129.739 |
| 0.005 | Binomial | 279.972 | 280.952 | 278.640 | 279.643 |
| 0.005 | Beta-binomial | 122.763 | 123.330 | 123.906 | 124.521 |

Comparing the two matched-offset columns, the difference between the binomial and beta-binomial penalties changes from 150.392 to 147.887 in the wide receiving run and from 157.621 to 155.122 in the narrow run. The receipt carries the wide binomial equality gradient `3.62e-3` and narrow beta-binomial maximum gradient `1.36e-4`. Will can repeat this audit after Torkel supplies the original producing runs. A joint refit and the held-out scoring freeze remain open. [Convergence diagnostics](2026-12-10_will_pilot_profile_start_receipt.md) · [Release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Validation and replay

Download the 207 `csv_url` entries from 2013 W02 through 2016 W51 using the [committed ledger](../data/japan-idwr-preliminary-2013-2019.csv). Save each as `<week>.csv`, such as `2013-W02.csv`. The command verifies the committed ledger, every selected archive digest, the pinned panel, run and profile files, and the score members. Keep the final and preliminary count and site rows paired within each vintage.

```sh
python3 -B scripts/audit_pilot_japan_site_offset_scores.py "$PILOT_BUNDLE" "$PROFILE_DIR" \
    --run-sha256 "$INDEPENDENT_RUN_SHA256" --preliminary-archive "$PRELIMINARY_IDWR_DIR" \
    > "$RECEIPT"
```

The wide and narrow receipts have SHA-256 `afdf39e17046a3b075b3a3f1cb912f2ab67b0fa363783c372ae0223007e92a24` and `f65cc3fda923b889ebd376c74c0bcaf888524e7db9b8c73eddc31b5ec31dd525`. An independent integer enumeration and SciPy NB2 replay checked all 414 source pairs and 96 prefecture-level archived score changes, with a maximum score discrepancy of `2.26e-12` log units. A changed W51 file failed its pin before output. [Receiving run digests](2026-12-10_will_pilot_joint_training_scores.md#reproduce)

The earlier site-offset command on starting main failed because it omitted the report verifier’s required target. Passing the all-location target restores both published default receipt hashes. The new fixture exercises the all-location report, an incorrect target and the archived refits. All 295 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed. [Default receipts](2026-12-11_will_japan_site_offset_score_sensitivity.md#verify-and-reproduce) · [Regression fixture](../scripts/test_audit_pilot_japan_site_offset_scores.py)
