**Ready for review**

# Can same-country transfer scores identify a shared weather response?

**The best transfer score did not reliably identify the model closest to the true seasonal forcing.** In the first synthetic Midwest example, the country-mixed network recovered the forcing most closely but won only 2 of 2,000 calibrated comparisons. Harmonics won 1,258, even though the same neural weather response generated all four locations’ data.

[M4 #108](https://github.com/will-s-hart/rsv-seasonality/issues/108) · This sensitivity informs the blind and calibrated transfer rules in the [freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411) · Base `main` at `2409e8b320d89b2f9411be2ef62f035639aaaf03`.

## Synthetic results

I [fitted five models](../scripts/synthetic_transfer_pooling.jl) to a single synthetic panel, leaving out each location in turn, then [redrew the 52 complete 2017 target weeks](../scripts/synthetic_transfer_summary.jl) 2,000 times. Each repeat gave every model the same counts. The training fits, donor, weather, exposure and reporting multipliers stayed fixed. For training draw 1, the table counts wins by summed weekly log predictive mass in the order **harmonics / linear / shared neural / country-mixed neural / donor-only neural**. A dash marks exclusion from both rankings.

| Synthetic target | Blind wins | Calibrated wins | Smallest daily forcing error |
| --- | --- | --- | --- |
| Northern Japan | 0 / 0 / 2,000 / 0 / 0 | 0 / 0 / 2,000 / 0 / 0 | Shared 0.0323 |
| Southern Japan | – / 2,000 / 0 / 0 / – | – / 2,000 / 0 / 0 / – | Linear 0.0534 |
| North-eastern US | 2 / 0 / 1,998 / 0 / 0 | 205 / 0 / 1,792 / 3 / 0 | Linear 0.0564 |
| Midwestern US | 2,000 / 0 / 0 / 0 / 0 | 1,258 / 65 / 675 / 2 / 0 | Mixed 0.0521 |

Daily error is the root mean square difference in log reproduction after centring the fitted and true forcing separately over the 364 scored days. For harmonics this includes the seasonal terms. The comparison measures the shape experienced at the target. It does not determine the surface away from those weather points.

In the north-east, linear and shared neural had similar forcing errors (0.0564 and 0.0578), yet linear never won. In the Midwest, calibration changed the winner in 742 of 2,000 repeats. The donor supplies its fitted opening state, transmission intercept, reporting scale and dispersion. In the [US simulation](../scripts/synthetic_two_country.jl), the north-eastern donor and Midwest target have different baseline reproduction potentials (1.85 and 1.80) and different reporting scales (0.00020 and 0.00006). Calibration can rescale the positivity odds but cannot correct the timing of susceptible depletion.

**Follow-up prompted by the Midwest result.** I refitted all five models twice with fresh training and calibration counts on the same weather. The table shows mean calibrated log scores across 2,000 paired 2017 draws per training draw. Its first row reuses the Midwest comparison above. Higher is better. The shared fit failed the gradient check on draw 2, so only four models competed there.

| Training draw | Harmonics | Linear | Shared | Mixed | Donor only | Most calibrated wins | Smallest forcing error |
| --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| 1 | −106.61 | −110.55 | −107.58 | −109.97 | −120.72 | Harmonics 1,258 | Mixed 0.0521 |
| 2 | −106.99 | −110.90 | – | −109.66 | −124.66 | Harmonics 1,567 | Mixed 0.0201 |
| 3 | −109.04 | −111.34 | −107.23 | −112.28 | −108.45 | Shared 1,382 | Shared 0.0243 |

Harmonics beat mixed by **3.36, 2.67 and 3.24** mean log units despite larger daily forcing errors (0.0959, 0.0942 and 0.0912). Mixed also came closer to the weekly pattern. After removing the mean error in log positivity odds, mixed had lower root mean square error on every draw (0.238, 0.205, 0.238) than harmonics (0.277, 0.290, 0.265). A constant odds multiplier leaves that centred error unchanged.

The repeats isolate weekly observation noise. For 2,000 independent repeats the largest possible Monte Carlo standard error of a win percentage is 1.12 percentage points. Three training draws on one constructed weather history cannot estimate how often a model will win in the pilot.

**Implication and next action for M4.** Keep blind and calibrated scores separate. A transfer win alone cannot establish how much of the climate response is shared. Will and Torkel can retain the [approved primary comparison and eligibility](https://github.com/will-s-hart/rsv-seasonality/issues/108#issuecomment-7769698502) when tagging the configurations. These simulations do not qualify either cross-country fold. These results concern constructed histories through 2017. The continuous regional weather file and isolated observation exports were absent. To repeat this on pilot weather, Torkel needs to replace the fixture with the four locations’ pinned daily temperature and specific humidity, demography and native exposures from the opening days through 2017. No held outcomes are needed.

<details>
<summary>Design, qualification and reproduction</summary>

I used the [illustrative climates and populations](../scripts/synthetic_two_country.jl), [constructed exposures](../scripts/synthetic_linear_promotion.jl) and a fixed four-unit tanh response. The teacher used all four training histories. Weather seed 2026121801 stays fixed. Observation seeds are 2026121901–2026121903. For the 2,000 repeats, multiply each seed by ten and add the location’s row number in the first table. Each fit used zero lag and the three retained locations’ equally weighted 2013–2016 weather for scaling and centring. The donor-only network used the same reference and only its own observations. This gives the relevant location-specific fit because its country has just one retained location. Shared and mixed networks used all three locations, with L2 0.1 and a further penalty of 0.4 on the mixed readout deviation.

Fitting used 623 weeks when omitting Japan’s northern or southern location and 622 when omitting a US location, with 207 or 208 weeks respectively for the donor-only fit. The daily state advanced through crossing weeks. Japan used NB2 counts with a sentinel-site offset. The US used beta-binomial PCR positives given tests. Each fit estimated one dispersion per represented country. The generating values were 15 and 350. I applied the same-country donor’s parameters to each target’s own weather, demography, calendar and exposure. One multiplier adjusted the mean or positivity odds using only target training weeks.

**28 of 30 fits passed** the maximum absolute gradient limit of `1e-4`. I excluded the donor-only network for southern Japan (`3.62e-4`) and the shared network on Midwest draw 2 (`2.87e-3`). The southern Japan harmonic fit had no interior NB2 calibration root within log bounds [−4, 4], so I omitted it from both win counts. All US multipliers met the `1e-6` log-likelihood tolerance.

The [configured](../configs/frozen/) harmonic fits had 24 starts for northern Japan and the Midwest, eight elsewhere. All other fits had eight. The optimiser used seed 20261209, up to 1,000 L-BFGS iterations and the standard [refinements](../scripts/pilot_training_profile.jl). The largest third-best minus best objective before final refinement was 1.37. The largest passing gradient was `9.79e-5`. Passing the gradient test establishes local convergence only.

From this branch, use the [pinned fitting environment](../environments/pilot-profile/README.md) and a fresh output directory. For a snapshot without Git metadata, set `RSV_SOURCE_COMMIT` to the base above. Each fold can run separately.

```sh
set -e
out=results/synthetic_transfer_pooling/shared
for id in JP-01 JP-47 hhs1 hhs5; do
    julia --startup-file=no --threads=4 --project=environments/pilot-profile \
        scripts/synthetic_transfer_pooling.jl "$out" shared 1 "$id" || exit 1
done
julia --startup-file=no --project=environments/pilot-profile \
    scripts/synthetic_transfer_summary.jl "$out" shared 1 2000 "$out/summary-1"
for draw in 2 3; do
    julia --startup-file=no --threads=4 --project=environments/pilot-profile \
        scripts/synthetic_transfer_pooling.jl "$out" shared "$draw" hhs5 || exit 1
    julia --startup-file=no --project=environments/pilot-profile \
        scripts/synthetic_transfer_summary.jl "$out" shared "$draw" 2000 "$out/summary-$draw" hhs5 || exit 1
done
```

**Original run.** Julia 1.13.5 used the manifest for 1.12.6. In a disposable Git copy, `make check`, `make test-profile`, `make docs` and Git whitespace checks passed. The fitting suite included [149 new checks](../test/synthetic_transfer_pooling.jl) on calendars, scaling, outcome isolation, gradients and resampling. Every selected fit passed population balance and reproduced its penalised objective within `1e-6`. The first batch timed out partway through the US fits. Both US folds were then run to completion. I added the single-fold command and fixed the weather across later draws. Replaying the saved fits reproduced their available target tuning scores within `1e-8`. The first four-fold summary reproduced byte for byte. The alternative country-specific teacher was tested on fixtures only.

**Retry.** The tables above come from the original run. Its temporary outputs were deleted before the retry. I restored the Makefile and registered the transfer tests inside the [existing recovery suite](../test/pilot_recovery_grid_summary.jl) in a separate Julia module. The fitting and scoring code is unchanged. The pinned environment instantiated successfully. I checked that all eight sets of win counts total 2,000 and that the relative evidence links resolve. The fresh Midwest reproduction command reached its nine-minute limit without a summary. Checks with the revised test registration were still pending at handoff. The original checks above apply to the standalone test invocation. To check the new registration directly, run `julia --startup-file=no --project=environments/pilot-profile test/pilot_recovery_grid_summary.jl`.

</details>

Run: 2026-12-18 07:00

## Publication record

Starting commit `2409e8b320d89b2f9411be2ef62f035639aaaf03`.

Static checks passed. Runtime tests await CI, which runs when a pull request is opened from this branch.

Published on branch `torkel/2026-12-18-m4-synthetic-transfer-pooling` for review; it is not merged into `main`. [Open a pull request](https://github.com/will-s-hart/rsv-seasonality/compare/main...torkel/2026-12-18-m4-synthetic-transfer-pooling?expand=1).

- Edited `notes/results.md`
- Added `reports/2026-12-18_torkel_codex.md`
- Edited `scripts/README.md`
- Added `scripts/synthetic_transfer_pooling.jl`
- Added `scripts/synthetic_transfer_summary.jl`
- Edited `test/pilot_recovery_grid_summary.jl`
- Added `test/synthetic_transfer_pooling.jl`
