# Shared reporting concentration with fitted synthetic US openings

8 December 2026 · Starting main `207021120a513a2019064bcb1b27578ec3086f79` · [Issue #65](https://github.com/will-s-hart/rsv-seasonality/issues/65)

Fitting one reporting concentration jointly with the opening, intercept and odds parameters preserved the binomial training winner in all 12 synthetic seeds under both opening histories. Fixed concentration 350 selected `(0, -0.25)` every time. The planted pair won in two long-history runs and four native-history runs under both the binomial and fitted rules. This comparison covers the three equal-sum candidates. [Earlier fixed-concentration comparison](2026-12-08_will_synthetic_opening_joint_grid.md)

## Comparison

The joint fit reuses the binomial-generated observations and trajectory grid from the [fixed-concentration comparison](2026-12-08_will_synthetic_opening_joint_grid.md). Each of the three equal-sum coefficient pairs has 208 complete training and 52 tuning weeks per location in each of 12 seeds. The long history uses the generating start and state. The native history searches all 40 opening states. Both search the same 49 intercept points and a local odds multiplier of 0.1–20 at every concentration. The previously [fitted dispersion replay](2026-12-08_will_synthetic_opening_reporting.md) compared 23 candidates with the opening and intercept held at their prior fits.

The grid contains 21 log-spaced finite concentrations from 20 to 1,000,000, the fixed comparison at 350 and the exact binomial limit. At each concentration, refit both locations' trajectory and reporting parameters on training weeks. Choose one concentration per candidate and opening rule by summing the two local training maxima. A gain of at most `1e-6` log units favors the exact limit. The odds search uses the previous 17-point logarithmic bracket and 24 iterations of local golden-section refinement. The fitted concentration is selected on the tested mesh. Each tuning score applies the corresponding candidate's selected training fit to the same tuning weeks. [Method](../notes/synthetic/synthetic-two-country-renewal.md#fit-one-pcr-concentration-with-the-opening-and-reporting-parameters)

| Opening history | Reporting concentration | Wins for `(-0.25, 0)` | Wins for planted pair | Wins for `(0, -0.25)` | Median tuning loss to best candidate |
| --- | --- | ---: | ---: | ---: | ---: |
| Long | Binomial limit | 10 | 2 | 0 | 0.155 |
| Long | Fixed 350 | 0 | 0 | 12 | 0.000 |
| Long | Fitted | 10 | 2 | 0 | 0.191 |
| Fitted native | Binomial limit | 8 | 4 | 0 | 0.936 |
| Fitted native | Fixed 350 | 0 | 0 | 12 | 0.000 |
| Fitted native | Fitted | 8 | 4 | 0 | 0.000 |

Tuning loss compares the training winner with the highest tuning score among the same three candidates, using each candidate’s training fit. A fitted native winner selected concentration 2,604–13,195 and improved the pooled binomial training score by 1.63–46.91 log units across the seeds. The long-history winner selected a higher concentration in each matched seed, reaching 114,870 on the finite mesh and choosing the binomial limit in three seeds. The long-history training gains were 0–2.16 log units. With concentration fitted, the best native score trailed the best long-history score by 19.63–111.92 log units. Fitting reporting dispersion can absorb part of the short-history discrepancy even in these binomial-generated observations.

Will can extend this fit to all 23 synthetic candidates, including the full weak-direction grid. Will and Torkel own the empirical reporting and opening rules for the four-location pilot. [Pilot freeze](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

Generate the 49-point synthetic input with the [fixed-concentration export command](2026-12-08_will_synthetic_opening_joint_grid.md#reproduction-and-checks). That command uses the pinned readout `72dd5a82ecf7943be313648f3fd466d23cb90c13` and opening-fit source `4df7469e52ca0734542d647dca43748e04c6d948`. Set `grid` to the export root containing `run.toml` and the 12 seed directories. Concatenate `weeks.csv` then `grid.csv` for each seed in increasing order to reproduce SHA-256 `ad3f361b2ec0c0e140b5c6bdb83910533b3c8083af0dcb66465bd5ae5f174d29`. The `run.toml` digest is `1195674cd0d77153b13baef7f1cf6a4f0768f92bb75335a961df37d9f1dc5880`. This replay used Julia 1.11.2, Python 3.12.14, NumPy 2.3.5 and SciPy 1.17.0.

```sh
out=results/synthetic-us-opening-free-concentration
mkdir -p "$out"
for seed in $(seq 20261202 20261213); do
    python3 -B scripts/profile_synthetic_us_opening_concentration.py \
        "$grid/$seed" "$out/$seed.csv" || exit
done
```

The default grid took about eight minutes of CPU time per seed in the scheduled runner. The seed fits can run independently. Each seed CSV includes the 276 fitted concentration–candidate–opening–location rows, their training and tuning log likelihoods, the local opening, intercept and odds fit, and the flag for the shared training selection. To repeat the denser mesh for a seed, supply `--concentration-points 41` and a separate output path.

## Validation

The exact binomial and fixed-350 fits reproduce the earlier grid in all 288 rows. Independent scalar log masses reproduce all 6,624 log scores within `3.01e-7` log units. A separate derivative-bracketing optimizer sampled 33 positions across the odds interval and refit all 12,054 local trajectories at the selected concentrations in seed `20261202`. It recovered the 12 selected opening and intercept fits within `8.7e-9` training log units.

On the 41-point mesh for seed `20261206`, all common concentrations give identical fitted scores. The training winner is `(-0.25, 0)` with both histories at both resolutions. The native winner moves from concentration 4,472 to 3,412 with a training gain of 0.286 log units. The long-history winner selects 22,665 on both meshes. The finer result file has SHA-256 `098b9a9ea8082708b8219ede094cc6ea14bb0c08c1c5783ad05b1fff0af036d5`. For seed `20261202`, refitting at the two adjacent geometric midpoints around each native candidate’s peak also preserved the winner. The margin for the planted pair moved from 1.354 to 1.499 log units. The same midpoint check in seed `20261213` kept the smallest default-grid native winning margin at 0.541 log units and preserved the planted winner.

Changing the seed's synthetic tuning counts changes all 276 tuning scores while preserving every fitted parameter, concentration selection and training score. The command rejects the previous truncated trajectory fixture before writing a CSV. All 217 Python fixtures pass, including shared-concentration selection and the exact-limit tolerance. Julia setup passes on 1.10.14 and 1.11.2. Concatenate the 12 default result files in seed order with their headers to obtain SHA-256 `eb4dcd5feb8652f491fb304e02fa425b13bb5e1eda1bc44bbfcb463e511dd142`.
