# Verify the inputs to the first measured-weather training profiles

10 December 2026 · Will · [Training profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Producing draft #212](https://github.com/will-s-hart/rsv-seasonality/pull/212)

Both receiving runs match the full baseline training export, including the exact 830 native intervals, observed counts, denominators and units, and inclusive daily indices. The run records, staged weekly panel, regional weather and all four flat daily demography files agree with their independent pins. The input check can run before the draft's numerical replay.

## Reproduce the input check

```sh
python -B scripts/check_pilot_training_profile_inputs.py PANEL WEATHER_DAILY RUN_DIRECTORY \
  --run-sha256 INDEPENDENT_RUN_TOML_SHA256
```

Supply the run digest from the relevant published handoff and place `run.toml`, `training-keys.csv` and `training-observations.csv` in the run directory. The command verifies the run digest, compares its weekly, weather and demography claims with the release manifest, and verifies the supplied files. It then checks the exact training keys and regenerates the observation export for the recorded screen. The producing Julia script saves the Python exporter’s output directly, so the check requires byte equality with the same UTF-8 CSV writer. That preserves each count, denominator and type, one-based day index, native date, and source label. The receipt reports digests, row counts and denominator totals. [Release input manifest](../data/analysis-inputs.toml) · [Independent review](https://github.com/will-s-hart/rsv-seasonality/pull/212#issuecomment-7578293886)

## Receiving evidence

The input panel rebuilt from 29 pinned surveillance files and four committed demography inputs on Julia 1.11.2. The release verifier matched 1,460 weekly intervals, 10,224 daily demography rows including terminal dates, and the measured weather delivery. The two preserved receiving records were checked against the run digests in the [9 December receiving report](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles).

| Artifact | SHA-256 |
| --- | --- |
| Wide receiving `run.toml` | `948c4b427992d2f31ee12b38e78921c63c4a7c43ef729a218fd90e2fadcdcc94` |
| Narrow receiving `run.toml` | `fb0ad7f8497bd1cb47c8497d1fe32eaff72b29dc5f67ec9f0a3f391cc0920872` |
| Both `training-keys.csv` exports | `df5ce8738b82b5ce1c2270a8f6a513287c761b247ef6ebd056ebaca8d8dc2526` |
| Both `training-observations.csv` exports | `5492a9dfd3a95920f1c30e285c700fe51eb44b30e9d5b6d6aa5638540ecabdae` |

| Location | Training rows | Recorded exposure |
| --- | ---: | ---: |
| Hokkaido | 207 | 29,519 sentinel site-weeks |
| Okinawa | 207 | 7,035 sentinel site-weeks |
| HHS Region 1 | 208 | 53,365 PCR tests |
| HHS Region 5 | 208 | 344,733 PCR tests |

A copied receiving export with a changed count and unchanged training keys was rejected even after updating the member hash and supplying the rewritten run’s exact digest. A substituted HHS Region 5 demography file was rejected after updating its run pin and supplying the rewritten record’s digest. Focused tests also reject altered exposure, denominator type and day indices. All 248 Python fixtures passed. Julia 1.11.2 setup and all 23 root test sets passed.

The evidence covers the two receiving inputs. The original producing files are pending and the check does not replay fits, score outcomes or resolve the reported convergence flags. Torkel can add both original `training-observations.csv` files to the existing producing handoff. Will can run the input check with each original published run digest before comparing the paired regional scores. [Artifact handoff #65](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7566380304) · [Joint release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
