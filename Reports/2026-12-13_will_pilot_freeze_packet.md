# Verify the retrospective pilot freeze packet inputs

13 December 2026 · [Starting main `06c4ddaa139040a9d4d4d59b42e62565a128a1a5`](https://github.com/will-s-hart/rsv-seasonality/commit/06c4ddaa139040a9d4d4d59b42e62565a128a1a5) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The [freeze packet](../notes/pilot/pilot-freeze-packet.md) puts the accepted source and cutoff decisions, verified observation and exposure support, and access sequence in one place for the 20 December status review. It records the open scoring, transfer, observation, comparator, and numerical decisions with their owners.

## Validation

The staged panel archive, all ten extracted members and all seven files in the measured weather bundle matched their recorded SHA-256 values. The receiving command validated the native join, four demography members and both Region 5 clocks. Its two receipt hashes matched the public pins and the emitted index matched SHA-256 `189ddbd881722896a9b0cdb0d6b5abe25336c2e7edd0ada485166b2af8827d99`. This run verified the source pin references in the staged metadata. The underlying provenance and original source downloads are documented in the earlier source audits. [Release receipt index](../data/README.md#pilot-release-receipt-index) · [Surveillance provenance](../notes/audits/surveillance-audit-2013-2019.md)

An independent CSV pass checked the local weekday, seven-day span, model-day indices and complete-period assignment for all 1,460 staged rows. It reconstructed the role-specific native keys for seven folds and six screens, matching 7,443 evaluation row instances across all paired calendars. Each location's evaluation exposure agreed with the pinned receipt. It summed the response and denominator on the same rows for each baseline period and reproduced the Region 5 flag sensitivity. All seven denominator-only target exports matched their committed digests and contained neither counts nor source flags. The pass is aggregate input QA and produced no fit, prediction or held-out score. [Fold and screen receipt](../notes/pilot/pilot-geographic-holdouts.md#observation-screen-support-by-fold) · [Prediction exposure pins](../data/analysis-inputs.toml)

```bash
set -euo pipefail
python3 -B scripts/check_analysis_inputs.py verify-pilot \
  "$PILOT_BUNDLE" "$WEATHER_BUNDLE" --receipt-index
python3 -B scripts/audit_pilot_fold_screen_support.py "$PILOT_BUNDLE" --evaluation-exposure
for target in none JP-01 JP-47 hhs1 hhs5 japan us; do
  python3 -B scripts/export_pilot_target_exposure.py "$PILOT_BUNDLE" \
    --target "$target" --verify-release | sha256sum
done
```

For the independent calendar check, derive the period by requiring both native dates to be inside the corresponding calendar-year window. Derive the first and last model-day indices from the inclusive native dates and the location's model origin. Count rows and sum `count` and `denominator` within each location and derived period. For the screen check, apply the test floor and CDC flag to the assigned PCR rows and compare the resulting key sets and evaluation denominators with the fold receipt. Keep the full weekly panel and common evaluation exposure receipt in the scoring workspace.

Will and Torkel can review the decision rows and record the agreed settings or the remaining blockers in #108. Torkel can attach the original producing records, lag, retained likelihood keys, opening and target input choices under #65. Will can then verify the actual fitting and scoring handoffs. [Release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Producer evidence #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)
