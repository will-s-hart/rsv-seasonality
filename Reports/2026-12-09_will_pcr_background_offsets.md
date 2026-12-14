# Fixed PCR background candidates for the first training profile

9 December 2026 · Starting main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Training profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The export supplies two directly comparable PCR background candidates on all 416 complete baseline or 380 screened training weeks. On baseline support the seasonal candidate ranges from 85.18% to 99.86% of reported tests in HHS Region 1 and 84.09% to 99.68% in Region 5. The tests themselves stay fixed as the binomial and beta-binomial denominators. [Training-year evidence](2026-12-09_will_pcr_background_training_years.md) · [Use in the profile](../notes/pilot/pilot-donor-pcr-background.md#candidate-backgrounds-for-the-first-all-location-training-profile)

| Training screen | Region | Weeks | Tests | Seasonal share range | Centred log-odds RMS shift |
| --- | --- | ---: | ---: | ---: | ---: |
| Baseline | HHS 1 | 208 | 53,365 | 0.85176–0.99856 | 0.04845 |
| Baseline | HHS 5 | 208 | 344,733 | 0.84093–0.99684 | 0.05609 |
| 100-test floor | HHS 1 | 172 | 51,774 | 0.85217–0.99866 | 0.04982 |
| 100-test floor | HHS 5 | 208 | 344,733 | 0.84093–0.99684 | 0.05609 |

At a fixed positive mean, replacing background `N` with `N × fitted negative share` shifts the log odds by `−log(fitted negative share)`. The last column removes the constant mean shift in each region, which a free local odds multiplier can absorb. The table describes the candidate background shapes. Changes in fitted parameters and the profiles still require the paired run.

### Reproduction

Use the pinned [pilot bundle](../data/README.md#receiving-check-for-the-four-location-pilot) with Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0. The command groups 2013–2016 complete native weeks by the year of their midpoint. It applies the existing intercept and annual sine–cosine reporting fit to the other three years of the same location on the selected support. It multiplies the candidate share by the omitted year’s reported tests and emits the interval key, tests and candidate background. Keep the files with the training run.

```sh
python3 -B scripts/export_pilot_pcr_background.py "$PILOT_BUNDLE" --screen baseline \
    > results/pilot-pcr-background-baseline.csv
python3 -B scripts/export_pilot_pcr_background.py "$PILOT_BUNDLE" --screen min_100_tests \
    > results/pilot-pcr-background-min-100.csv
```

Both exports reproduced byte for byte. Baseline SHA-256 `7fad06b771405e76b674b029fcd33957f93d8de162c9ae5cfc88b59b313a6948` and screened SHA-256 `e2b7e48502369ba611d7f990d56bcfbeba37fd04e5467be40af2c8f79c9b5fb1` were calculated on the panel at `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The keys and test totals match the existing fitting export. An independent Newton calculation agreed on all 796 week-by-screen negative shares within `3.61e-9`. Replacing a comparison year’s positives left its own export unchanged in all 16 region, year and screen combinations. The command rejected an altered panel before emitting a header. Julia 1.11.2 setup, all 223 Python fixtures and Git whitespace checks passed.

Torkel can specify the shared background column in the proposed baseline fit and compare an alternate column in a separately labelled sensitivity. Will can verify the column digest and the native keys from the likelihood. The same-region candidate uses training rows. The Japan-to-US transfer still requires a separate background rule. Both owners still need to agree on the reporting settings and joint freeze. [Proposed profile](https://github.com/will-s-hart/rsv-seasonality/pull/199) · [Release protocol](https://github.com/will-s-hart/rsv-seasonality/issues/108)
