# Screened observation exports for the four-location pilot

8 December 2026 · Validation base `f4f3382e2eaf7ccb4832181a6bbada45b9011d1a` · [Weather and likelihood support #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The fitting command can export the exact native weeks for any of the six existing observation screens. The same mask drives the fold receipt and the exporter. Each row retains its native dates, daily model indices, source identity and denominator. The screens cover baseline eligibility, PCR tests at the 25- and 100-test floors, the unflagged subset and both combinations. Japan uses its baseline eligibility in each sensitivity. [Command and input roles](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning)

| Example role | Baseline | At least 25 tests | At least 100 tests |
| --- | ---: | ---: | ---: |
| All-location training | 830 | 813 | 794 |
| All-location tuning | 208 | 208 | 208 |
| Training with Region 5 held | 622 | 605 | 586 |
| Separate Region 1 target calibration | 208 | 191 | 172 |

The 25- and 100-test screens remove 17 and 36 Region 1 training weeks, respectively. With Region 1 held, these losses occur in its separate calibration inputs. Every tuning role retains its complete eligible weeks under both volume screens. The exported indices still refer to the original daily grid when an early observation week is excluded. [Native reporting support](../notes/audits/weekly-reporting-qa-2013-2019.md#pcr-screen-support-in-the-two-us-pilot-regions)

## Reproduction and validation

```sh
python3 -B scripts/audit_pilot_fold_screen_support.py "$PILOT_BUNDLE" > results/pilot-fold-screen-support.json
python3 -B scripts/export_pilot_fit_observations.py "$PILOT_BUNDLE" \
    --target none --purpose training --screen min_100_tests > results/pilot-training-min-100.csv
```

The weekly bundle matched SHA-256 `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e`. The fold receipt reproduced SHA-256 `2cf63afd9d485abab9e8b3c16bc5dd99d0b491298338cf5e3b5e6956cf3ed626`. For all 120 role and screen combinations, I compared the export’s ordered keys with the receipt and reproduced its full CSV by filtering the default export on those exact keys. All 20 default exports matched the previous command byte for byte. Replacing outcomes and flags on the 414 final evaluation rows and eight crossing weeks preserved every default and screened export byte for byte. The exporter selects the period and geography before applying availability and flag checks. The separate calibration role uses only target training weeks.

The screened CSV inventory has SHA-256 `94d016d582b14ea1582001f58fc9de001d9db847ed3f037560d3bb588e4dfc0a`. Each inventory line gives the file’s SHA-256, two spaces and the relative name `<target>/<purpose>/<screen>.csv`. The lines are sorted by relative name and end in a newline. All 201 Python fixtures and the Julia 1.10.14 and 1.11.2 setup checks and test suites passed on the validation base.

Torkel can use the screened native keys to align observation contributions in the likelihood profiles and record the daily propagation rule through excluded weeks. Will can check the fitted likelihood keys against the receipt. Will and Torkel own the screen, opening and scoring choices for the joint freeze. [Likelihood support #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot freeze #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
