# Receiving verification for the four-location pilot bundle

8 December 2026 · Starting main `6d676d4472bda47e57a839fd451899b66bc18aad` · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

One read-only command now checks the assembled four-location panel and its measured weather delivery against the analysis manifest. It verifies the native weekly file and all six weather artifacts, including the compressed cell archive. It checks the weather snapshot and group in the delivery receipt, streams the archive to count cell-days, and compares the independent reconciliation receipt with the measured counts and the replayed native join. The join reproduces the pinned receipt byte for byte and includes both HHS Region 5 clocks. [Manifest and command](../data/README.md#receiving-check-for-the-four-location-pilot) · [Weather inventory #147](https://github.com/will-s-hart/rsv-seasonality/pull/147)

    python3 -B scripts/check_analysis_inputs.py verify-pilot "$PILOT_BUNDLE" "$WEATHER_BUNDLE"

| Receiving check | Result |
| --- | --- |
| Native observation intervals | 1,460, including 830 training, 208 tuning, 414 held and eight unassigned intervals |
| Staged daily demography | 10,224 rows across four locations, including four terminal population rows |
| Measured daily weather | 6,038,634 cell-days, 12,810 clock-days and 10,248 region-days |
| Opening weather support | Seven preceding local dates per location |
| Native join receipt SHA-256 | `4e8302d5a32eab2c5353b14ffa0b8d3c4a4d7956016ea97bdf2c4529439aad8b` |
| Receiving receipt SHA-256 | `60e89dbd835529d18cd3d9e52e445cd5d65ea44908e461c2a3e1344740921d46` |

The panel metadata agreed with the 29 surveillance pins and four committed demography input pins. The daily files match the staging receipt, each full native model window and the committed flat-extrapolation output pins. The `verify` command covers the 79 original epidemiological artifacts. The measured archive and its rollup receipt supply the weather provenance. [Panel staging](../notes/modelling-methodology.md#first-pilot-inputs) · [Measured weather receipt](https://github.com/will-s-hart/rsv-seasonality/issues/22#issuecomment-7496047159)

Two runs on the rebuilt panel and pinned delivery produced identical JSON. File inventories and SHA-256 values matched before and after both runs across all 18 input files. A copy of the measured bundle with one extra byte in its native join receipt failed the committed hash check before writing a receipt. The initial six focused fixtures covered read-only delivery, weekly identity, compressed cell bytes and row counts, exact receipt replay, evidence consistency and terminal-day coverage. All 205 Python fixtures, Julia 1.11.2 setup and Git whitespace checks passed on the original branch.

The independent review found that a daily file built with linear extrapolation passed when its staging manifest supplied the matching hash. Fresh flat builds of all four files on Julia 1.10.14 and 1.11.2 matched byte for byte and supplied the new analysis-manifest pins. The revised checker reproduced the intact receiving receipt above. It rejected the full-window linear Hokkaido file with a matching staging digest and produced no receipt. The added regression checks that independent pin even when the daily calendar is complete. [Independent disposition](https://github.com/will-s-hart/rsv-seasonality/pull/158#issuecomment-7517903435) · [Output pins](../data/analysis-inputs.toml)

The receiving receipt uses hashes, dates, calendar assignments and the verified weather coverage. It keeps `analysis_ready = false` and the source freeze pending. Will can pair it with the common evaluation exposure receipt for the release packet. Will and Torkel own the final source, observation, opening, transfer and scoring rules before held-out scoring. [Common exposure evidence](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-on-common-evaluation-weeks) · [Pilot freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)
