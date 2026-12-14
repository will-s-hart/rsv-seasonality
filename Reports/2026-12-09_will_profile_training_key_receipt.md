# Verify the first profile’s published training-key digest

9 December 2026 · Starting GitHub main `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Training contrasts #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The four-location baseline export reproduces the `training-keys.csv` SHA-256 reported for both opening-history runs in draft #212. All 830 complete training intervals match the pinned weekly observations and the independently generated lag-zero calendar. The denominator verifier matches every site-week and PCR test summed in the draft's receipt. [Published profile report at `07bca16`](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md)

| Location | Native training weeks | First start | Last end | Recorded exposure |
| --- | ---: | --- | --- | ---: |
| Hokkaido | 207 | 2013-01-07 | 2016-12-25 | 29,519 site-weeks |
| Okinawa | 207 | 2013-01-07 | 2016-12-25 | 7,035 site-weeks |
| HHS Region 1 | 208 | 2013-01-06 | 2016-12-31 | 53,365 PCR tests |
| HHS Region 5 | 208 | 2013-01-06 | 2016-12-31 | 344,733 PCR tests |

The new panel build checked 29 surveillance pins and four committed demographic inputs, yielding 1,460 native observation intervals and 10,224 daily demographic rows including terminal dates. The fitting export preserved the same ordered keys as a direct read of the complete training rows. The independent Julia calendar gave an identical CSV for `target=none`, including the header and line endings. The baseline key file failed the 100-test screen with 36 unexpected Region 1 intervals. [Panel build](../notes/audits/weekly-observations-2013-2019.md#stage-the-retrospective-observation-panel) · [Key verifier](../notes/pilot/pilot-geographic-holdouts.md#verify-the-native-keys-supplied-to-a-training-profile)

| Artifact | SHA-256 |
| --- | --- |
| Staged weekly observations | `bd99a425b5c5701c1c2f4b3483902e384de0be847c0547f66fd63bad91a2fe1e` |
| Regional weather | `5db82de8f5196456b5637268e15afbfd7759804475458ec26b5754a5a81093c3` |
| Reconstructed all-location key CSV | `df5ce8738b82b5ce1c2270a8f6a513287c761b247ef6ebd056ebaca8d8dc2526` |
| Reconstructed denominator receipt JSON | `3b4bc8e9dc2edc0dcb40e2aa2618fa7d2ae1ce29b2acad491535ed4746513e05` |

## Replay the receipt

Use the staged pilot and pinned regional weather. The final `0` selects lag zero. Set `DIAGNOSTIC` to a new local output directory.

```sh
julia --startup-file=no --project=. scripts/pilot_weather_directions.jl \
  "$REGIONAL_WEATHER" "$DIAGNOSTIC" 0
awk -F, 'NR == 1 || $1 == "none"' "$DIAGNOSTIC/weeks.csv" \
  > "$DIAGNOSTIC/all-location-training-keys.csv"
python3 -B scripts/verify_pilot_training_keys.py \
  "$PILOT_BUNDLE" "$DIAGNOSTIC/all-location-training-keys.csv" \
  --screen baseline --target none --training-denominators \
  > "$DIAGNOSTIC/training-denominators.json"
sha256sum "$DIAGNOSTIC/all-location-training-keys.csv" "$DIAGNOSTIC/training-denominators.json"
```

The published run record digests identify files that remain in the producing environment. The scheduled runner accessed the profile code and report and reconstructed the receipt from pinned inputs. GitHub Actions and Releases exposed no saved profile artifacts. The verification covers the exact published key digest and its denominators. Replay of the emitted weekly scores and recorded fit settings awaits the producing run records and score files. Torkel can arrange receipt of both run records and the paired weekly files for weak-axis zero and the selected optima, plus the direct country-equality point. Will can check their hashes and counts, reconcile the score sums by region, and bind the common reported-test background to the receipt. Will and Torkel own the joint freeze. [Profile outputs and scope](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/Reports/2026-12-09_department_training_likelihood_profiles.md#verification-and-artifacts) · [Paired score verifier #201](https://github.com/will-s-hart/rsv-seasonality/pull/201)
