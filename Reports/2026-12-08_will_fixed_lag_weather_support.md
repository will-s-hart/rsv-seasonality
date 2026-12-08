# Fixed-lag weather support matches the pilot training weeks

8 December 2026 · Measured weather replay of Torkel’s branch at `87b4e0f822792396040b0eeb514c075cdf4544b0` · [Source report](https://github.com/will-s-hart/rsv-seasonality/blob/87b4e0f822792396040b0eeb514c075cdf4544b0/Reports/2026-12-08_2_torkel_codex.md) · [Climate contrast tracker #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

The fixed-lag diagnostic ran at 0 and 7 days on the verified 10,248-row regional ERA5 file. Both runs exported the same 4,150 fold-by-location-week keys. Every key and interval end matched the staged observations and the baseline eligibility receipt across all seven folds. Each Japanese prefecture contributed 207 training weeks and 1,456 predictor days. Each US region contributed 208 training weeks and 1,463 predictor days. The predictor histories include the opening crossing used in daily propagation. The crossing contributes no training observation. A seven-day lag shifts both ends of each predictor window back seven days. Both lags use the same location-balanced scaling reference on the 1,461 dates from 1 January 2013 through 31 December 2016. Each reference location-day has weight `1/5,844`, `1/4,383` or `1/2,922` in the four-, three- or two-location folds. [Observations and fold support](https://github.com/will-s-hart/rsv-seasonality/blob/046fbe199d1f61f483fe4a3cdbaddedf952a830c/notes/pilot-geographic-holdouts.md#observation-screen-support-by-fold) · [Verified weather inventory](https://github.com/will-s-hart/rsv-seasonality/pull/147)

The five folds retaining both countries had ranks 2, 3 and 4 for the shared, mixed and separate fixed-feature designs at both lags. Holding out a country left rank two in each design. Its country-specific columns are zero because the training fold contains no days from that country. The table gives the smallest **nonzero** singular value in each case. In the all-location mixed design the weakest supported direction at lag 0 is approximately `(-0.573, 0.545, 0.612)` in coefficient order `(x, Jz, Uz)`, up to overall sign. Across the 21 fold/design comparisons the weakest supported vectors at the two lags differ by less than 0.013 degrees after aligning signs.

| Held target | Baseline training weeks | Shared, lag 0 / 7 | Mixed, lag 0 / 7 | Separate, lag 0 / 7 |
| --- | ---: | ---: | ---: | ---: |
| None | 830 | 5.768 / 5.775 | 4.509 / 4.512 | 3.835 / 3.837 |
| Hokkaido | 623 | 5.431 / 5.437 | 3.543 / 3.543 | 1.671 / 1.671 |
| Okinawa | 623 | 4.754 / 4.757 | 3.878 / 3.880 | 2.228 / 2.228 |
| HHS Region 1 | 622 | 5.170 / 5.177 | 3.933 / 3.936 | 2.546 / 2.547 |
| HHS Region 5 | 622 | 5.194 / 5.200 | 3.955 / 3.958 | 2.797 / 2.798 |
| Japan | 416 | 4.057 / 4.060 | 4.057 / 4.060 | 4.057 / 4.060 |
| United States | 414 | 4.282 / 4.284 | 4.282 / 4.284 | 4.282 / 4.284 |

## Verification and scope

Julia 1.10.14 and 1.11.2 both passed setup and all 23 test sets, including the 22 assertions for this diagnostic. Both versions also ran the measured diagnostic and returned identical weekly keys, support rows, and singular values. Supported vectors matched to sign. The output hashes below use Julia 1.11.2. The 190 Python fixtures and Git whitespace check passed on the exact branch. The branch also passed a clean three-way integration check against main at `6d676d4472bda47e57a839fd451899b66bc18aad`. An independent Python/NumPy 2.3.5 calculation derived window endpoints from the staged intervals, rebuilt the 40 lag-by-fold-by-location support records, restandardized the pinned weather, and used eigendecomposition of each design’s Gram matrix. The largest absolute difference across all singular values was `8.4e-14`. Independently computed supported directions agreed up to sign within a cosine difference of `6e-16`. The reference means, population standard deviations and location-day weights matched to absolute differences below `2e-15`.

```sh
julia --startup-file=no --project=. scripts/check_setup.jl
julia --startup-file=no --project=. test/runtests.jl
julia --startup-file=no --project=. scripts/pilot_weather_directions.jl "$REGIONAL_WEATHER" "$RESULTS/lag0" 0
julia --startup-file=no --project=. scripts/pilot_weather_directions.jl "$REGIONAL_WEATHER" "$RESULTS/lag7" 7
```

| Input or output | SHA-256 |
| --- | --- |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Staged weekly panel | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Baseline fold support receipt | `2cf63afd9d485abab9e8b3c16bc5dd99d0b491298338cf5e3b5e6956cf3ed626` |
| Julia diagnostic source | `09e36e428132e8079c7f8ef63b5795f97743ea071519a79588fa0590c6fd912a` |
| Both `weeks.csv` files | `a747f54ad762aad32a76c95656c6a4d32998a419a1c747c2a623c1ebcf8a8271` |
| Lag 0 `support.csv` | `6cd1cb1152d2e250c4387598452639abe5df7bfcd56d4f015239f10425d07900` |
| Lag 7 `support.csv` | `0488e338336852b42210edff484a0fdc4ccf26fc8fa203f8b4439d048900168b` |
| Lag 0 `directions.csv` | `b74566015a9bfa03f907a48a57dd6f6fddd4c5f1aac0dfbe9be5989af268607c` |
| Lag 7 `directions.csv` | `d471f6863acd20a3b06d0770c7376caaaf994af63bcf2b307a96357b2295ad2c` |

These ranks and directions describe daily weather geometry after location centering. Only baseline training keys, dates and weather enter the geometry check. Weekly likelihood profiles and held scoring follow the joint freeze. The observation screens change likelihood support. In the all-location fold, the 100-test screen drops 36 baseline training weeks and the flag screen drops three. The daily state still needs a documented weather and propagation rule for excluded observation weeks. Torkel can publish target-to-training weather distances and profile the weakest supported directions on recorded native keys. Will can reconcile the screened likelihood keys and assess reporting and opening assumptions as part of the joint freeze. [Profile request](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
