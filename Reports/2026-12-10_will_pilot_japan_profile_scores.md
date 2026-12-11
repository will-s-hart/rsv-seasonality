# Verify the Japan training scores in the first measured profiles

10 December 2026 · Will · [Training profile #65](https://github.com/will-s-hart/rsv-seasonality/issues/65) · [Producing draft #212](https://github.com/will-s-hart/rsv-seasonality/pull/212)

An independent check reproduced 4,968 Japanese weekly log masses in the two preserved receiving runs. Each fit used 207 Hokkaido intervals with 29,519 sentinel site-weeks and 207 Okinawa intervals with 7,035 sentinel site-weeks. The maximum per-week difference was `1.06e-12` log units. All 24 prefecture-by-fit sums agreed with the separate receiving recurrence to within `9.55e-12`. [Earlier independent replay and run-record digests](2026-12-09_6_will_codex.md#independent-receiving-replay-of-the-first-training-profiles)

## Reproduce the check

```sh
python -B scripts/verify_pilot_japan_profile_scores.py PANEL RUN_DIRECTORY \
  --run-sha256 INDEPENDENT_RUN_TOML_SHA256
```

The receiving directory supplies `run.toml`, `profiles.csv`, `training-keys.csv`, and the selected pairs of `*-reports.csv` files. The draft writes these all-location reports alongside the PCR-only `*-weekly.csv` files. The check uses the weak-axis origin, country equality, and each saved law maximum from the verified profile table. It pins each selected member, matches the exact training interval set and the Japan counts and site denominators to the screened release panel, and recomputes the Japan NB2 log masses from the saved means and the run’s `japan_nb2_shape`. The shape was 15 in both runs. [Producing writer and input contract](https://github.com/will-s-hart/rsv-seasonality/blob/07bca164a5f9bc36e8a0a685e7e514f387d9a3df/scripts/pilot_training_profile.jl#L279) · [Release input manifest](../data/analysis-inputs.toml) · [Separate PCR check #201](https://github.com/will-s-hart/rsv-seasonality/pull/201)

| Profile point | Wide Hokkaido | Wide Okinawa | Narrow Hokkaido | Narrow Okinawa |
| --- | ---: | ---: | ---: | ---: |
| Weak-axis origin, index 3 | −0.039 | +0.083 | −0.046 | +0.071 |
| Country equality, index 1 | +138.659 | −0.359 | +140.147 | +0.038 |
| Country-axis maxima, index 4 | −0.732 | +0.755 | −1.035 | +0.893 |

The table gives the Japan log score from the beta-binomial PCR fit minus the score from the binomial PCR fit at the same profile point. Both columns use the same Japan NB2 law. Differences reflect the saved means from the two fitted solutions.

The check rejects a substituted weekly count, site denominator, interval, saved log mass or NB2 shape even after recomputing the corresponding member and run-record digests. All 252 Python fixtures and Julia 1.11.2 setup passed. The check uses saved training means and performs no propagation, refitting, or held-out scoring. It can run independently of the full profile-input preflight in [#243](https://github.com/will-s-hart/rsv-seasonality/pull/243).

Torkel can include the selected `*-reports.csv` pairs in the original producing handoff. Will can verify both Japan score sums with the original published run digests and add them alongside the PCR receipt. The original outputs, convergence review, and joint analysis freeze remain pending. [Producing handoff #65](https://github.com/will-s-hart/rsv-seasonality/issues/65#issuecomment-7566380304) · [Joint release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
