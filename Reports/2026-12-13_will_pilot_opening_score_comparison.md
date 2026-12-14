# Verify the paired country profiles at two opening ceilings

13 December 2026 · [Starting main `02824001a40e86f56124708226133dcc6c815c60`](https://github.com/will-s-hart/rsv-seasonality/commit/02824001a40e86f56124708226133dcc6c815c60) · [Climate identifiability #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The receiving command now verifies both country grids and their equality penalties against the same released training inputs. It checks independently supplied run-record digests, then accepts the 0.020 and 0.005 opening-history ceilings only when the other recorded fit settings agree. It allows a new binomial origin and hence a different grid at each ceiling. The command reuses the input, retained weather and joint score verifiers. The input receipt pins each key file and checks its interval set against the same staged weeks. [Retained input and score checks](2026-12-11_will_hokkaido_retained_profile_receipt.md) · [Country geometry check](2026-12-11_will_pilot_country_profile_geometry.md)

The equality penalty is the best saved country-grid log score minus the score with the two country joint-feature coefficients set equal. The receipt records each reporting law’s equality and maximum fit, its convergence flag and gradient, and the score changes by location. If several saved points tie, it retains them all and leaves the regional reduction across laws unspecified. The totals below use the two published four-location receiving replays on 830 baseline intervals at lag zero. [Previous decomposition and fit limits](2026-12-11_2_torkel_codex.md)

| Opening ceiling | Binomial penalty | Beta-binomial penalty | Reduction | Hokkaido | Okinawa | HHS Region 1 | HHS Region 5 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 0.020 | 278.049 | 128.064 | 149.985 | 139.391 | −1.114 | −15.880 | 27.589 |
| 0.005 | 279.972 | 122.763 | 157.209 | 141.182 | −0.855 | −10.243 | 27.125 |

The reduction across laws is 7.224 training log units larger at the narrow ceiling. Both archived grids select index 4 at their own coordinates and use index 1 for equality. The wide binomial equality gradient and narrow beta-binomial maximum gradient remain flagged at `3.62e-3` and `1.36e-4`. A separate SciPy calculation reproduced 6,640 weekly log masses used at those points, with largest location-sum discrepancy `6.73e-11`. The archived runs support a comparison of their saved grids. The producing replay remains responsible for the daily propagation, optimizer and original-run validation. [Four-location receiving run pins](2026-12-10_will_pilot_joint_training_scores.md#reproduce)

## Reproduce the receiving check

Supply the released panel and regional weather files and both profile directories. Each directory needs `run.toml`, `profiles.csv`, `training-keys.csv`, `training-observations.csv` and both score-member types for both laws at equality and at each selected maximum. The command uses Python with NumPy.

```sh
python3 -B scripts/verify_pilot_opening_score_comparison.py \
    "$PILOT_BUNDLE" "$REGIONAL_WEATHER_CSV" "$WIDE_PROFILE_DIR" "$NARROW_PROFILE_DIR" \
    --target JP-01 --wide-run-sha256 "$WIDE_RUN_SHA256" --narrow-run-sha256 "$NARROW_RUN_SHA256"
```

For the four-location receiving files, use `--target none` with wide run digest `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` and narrow digest `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872`. The combined JSON receipt had SHA-256 `9d333a6f748333b5df75940b2399cdd9d3d56dd0e1e33e139d57575a1584a43f` with NumPy 2.3.5. [Receiving files and individual receipt hashes](2026-12-10_will_pilot_joint_training_scores.md#reproduce)

An illustrative three-location handoff used the 623 pinned training intervals and fixed means and probabilities in both opening-ceiling records. A separate QR projection reproduced the retained geometry, and SciPy confirmed all 12 selected regional penalties. The command accepted reordered equivalent training keys and rejected seven altered deliveries, including a wrong run digest, a different fold, a changed non-opening bound and a rehashed altered training observation. All 302 Python fixtures, Julia 1.11.2 setup and all 25 Julia test sets passed.

Torkel can supply the actual Hokkaido-held-out records and their independently published digests with both law score pairs and fit diagnostics. Will can apply the receipt to the two producing runs. The three-location sensitivity and joint scoring freeze remain open. [Producing handoff #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Joint release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
