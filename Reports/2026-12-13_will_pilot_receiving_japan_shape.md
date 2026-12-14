# Japan NB2 shape at saved pilot training predictions

13 December 2026 · [Starting main `39bdf869e9aac500055f55f4b79cfe847dc037de`](https://github.com/will-s-hart/rsv-seasonality/commit/39bdf869e9aac500055f55f4b79cfe847dc037de) · [Training #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Estimating Japan’s NB2 shape at fixed saved predictions reduces the Japan–US climate equality penalty from 278–280 to 120–134 log units in the binomial PCR profiles, and from 123–128 to 68–76 in the beta-binomial PCR profiles. The location-specific shape also moves the best saved beta-binomial grid point from index 4 to index 3 at both opening ceilings. The contrast is sensitive to the Japan observation model even when the weekly predictions are fixed. [Earlier country grid check](2026-12-10_will_pilot_joint_training_scores.md) · [Original Japan score check](2026-12-10_will_pilot_japan_profile_scores.md)

## Conditional training comparison

The receiving files contain six country-grid points per US PCR law at each of two daily opening-history ceilings. Each point has 414 Japan and 416 US complete training intervals. I kept the saved weekly expected reports, Japan reporting scales, designated-site treatment and all US contributions fixed at each point. The existing shape of 15 supplies the reference. For each point, estimate one shared shape across Japan or one shape per prefecture by maximizing the Japan NB2 likelihood over 0.1–100,000. Add each prefecture’s change in score to the saved joint score and compare the best of the same six points with index 1, the exact equality point. [Training input and run pins](2026-12-10_will_training_profile_input_receipt.md#receiving-evidence)

| Opening ceiling | US PCR law | Fixed shape 15 | Shared shape | Prefecture-specific shapes |
| ---: | --- | ---: | ---: | ---: |
| 0.020 | Binomial | 278.049 | 119.769 | 130.413 |
| 0.020 | Beta-binomial | 128.064 | 71.146 | 76.139 |
| 0.005 | Binomial | 279.972 | 123.035 | 133.572 |
| 0.005 | Beta-binomial | 122.763 | 68.487 | 73.566 |

The shared estimates span 3.26–4.97. Prefecture-specific estimates span 3.44–7.17 for Hokkaido and 3.01–3.45 for Okinawa. The binomial-minus-beta-binomial penalty difference is 149.985 and 157.209 log units at the wide and narrow ceilings with shape 15. It falls to 48.623 and 54.548 under shared shape, or 54.274 and 60.006 with prefecture-specific shapes. This calculation describes flexibility in the observation likelihood on the saved trajectories. It neither refits the climate or renewal model nor resolves the saved convergence flags. The smaller fitted shapes can reflect mismatch in the means as well as reporting variation. [Original fit settings and numerical flags](2026-12-10_will_pilot_profile_start_receipt.md)

Will and Torkel can agree the shape options before matched full training refits, keep the original shapes as an explicit reference, and report the matched numerical dispositions and location contributions. Torkel still owns the original producing records. Will can replay both laws at the exact native keys and verify the revised scores after delivery. All calculations here use the training period. [Producing record handoff](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7671813440) · [Joint freeze packet](../notes/pilot/pilot-freeze-packet.md)

## Verification and reproduction

Use the released staging bundle, pinned regional weather and each of the two receiving copies. Use the run digests published in the earlier input and receiving receipts. Both receiving archives matched all 102 indexed member hashes. The command checks the measured weather and demographic pins, the 830-interval input export, both sets of weekly scores and the exact saved totals before changing Japan's shape.

```sh
python3 -B scripts/audit_pilot_receiving_japan_shape.py \
    "$PILOT_BUNDLE" "$REGIONAL_WEATHER_CSV" "$PROFILE_DIR" \
    --run-sha256 "$INDEPENDENT_RUN_SHA256"
```

The wide and narrow JSON receipts reproduced byte for byte at SHA-256 `deed9d246ce05f5f973a72d96c76cbab960b4d4600e809b5b71b2da22867d176` and `b296483676106b83e6e600831f3745cbe7a38bace4508bfe82d899c451ca92fc`. A changed run pin failed before receipt output. A separate bounded optimizer and log-mass formula reproduced 72 fitted shapes within `2.46e-6`, 144 prefecture scores at the recorded shapes within `8.08e-12` log units, and all 12 exact-grid penalties and maxima. The data receipt remains an independent check of archived receiving bytes. The corresponding original producing bytes remain pending. [Input receipt and exact run pins](2026-12-10_will_training_profile_input_receipt.md#receiving-evidence)
