# Same-country calibration across forecast origins and observation dispersions

Three of four same-country target folds yielded an eligible calibrated pair in 2016, compared with four in 2017. HHS Region 1 moved from favoring harmonics when blind to favoring linear weather after calibration in both years. In the 2017 sensitivity, either common donor NB2 shape removed Okinawa's ranking reversal. Region 1's reversal persisted under one of the two common PCR concentrations, with a calibrated lead of 0.21 log units. These empirical results inform the M4 fold eligibility and scoring rules. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Freeze proposal](https://github.com/will-s-hart/rsv-seasonality/pull/411)

## Earlier forecast origin

The 2016 comparisons refit both models in each fold using 465 complete 2013–2015 retained weeks, 155 per location. Each target separately contributed 155 calibration weeks from the same years. The models and the fitted reporting multipliers were then fixed for 2016 scoring. All eight retained fits met the maximum absolute gradient cutoff of `1e-4`. The selected Hokkaido harmonic training objective led the next-best seeded fit by 31.18 log units and was reached by one of 24 starts. [Earlier-origin fits and reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/2885fa34735246c32d62655eea529cdc4f120713/reports/2026-12-18_will_earlier_geographic_calibration.md) · [Hokkaido and Region 5 extension](https://github.com/will-s-hart/rsv-seasonality/blob/5c0f12026276978af7d64f638e1eb17c371b8e82/reports/2026-12-18_will_earlier_geographic_eligibility.md)

| Target | Common 2016 weeks | 2016 blind gain | 2016 calibrated gain | 2017 blind gain | 2017 calibrated gain |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 51 | +866.41 | +1,033.18 | +274.40 | +334.59 |
| Okinawa | 51 | −725.17 | Unavailable | −109.59 | +141.26 |
| HHS Region 1 | 52 | −24.79 | +15.88 | −18.72 | +15.26 |
| HHS Region 5 | 52 | +405.93 | +114.70 | +88.15 | +58.28 |

Each gain is linear minus harmonics in summed weekly log predictive mass on the same complete native weeks within each target and year. Each 2017 target has 52 scored weeks. Region 1's 2016 score fell by 63.44 log units for harmonics and 22.76 for linear weather after calibration. Okinawa's linear NB2 calibration log likelihood was still increasing at log multiplier +4, with derivative +210.95. The proposal requires an interior NB2 maximum for both roles, so Okinawa yielded a blind pair only in 2016. The earlier origin changes both the training and calibration windows and the scoring year. [2017 comparison](2026-12-17_will_same_country_calibration_tuning.md)

## Common dispersion in the 2017 comparisons

This sensitivity holds the saved donor forecast means or probabilities fixed. For each common dispersion, both roles use the indicated donor-fitted shape or concentration in the target's calibration likelihood and 2017 score. The multipliers are fitted separately by role on the same 207 Okinawa or 208 Region 1 calibration weeks from 2013–2016. All multipliers met the bounded calibration rule. [Dispersion-specific scores and reproduction](https://github.com/will-s-hart/rsv-seasonality/blob/4cf15f173af96c9009f6ae797942c4cb6f9320be/reports/2026-12-18_will_transfer_common_dispersion.md)

| Target | Observation dispersion | Blind gain | Calibrated gain |
| --- | --- | ---: | ---: |
| Okinawa | Each model's fitted NB2 shape | −109.59 | +141.26 |
| Okinawa | Harmonic NB2 shape for both (7.82) | −726.29 | −24.58 |
| Okinawa | Linear NB2 shape for both (4.66) | −652.17 | −14.16 |
| HHS Region 1 | Each model's fitted PCR concentration | −18.72 | +15.26 |
| HHS Region 1 | Harmonic PCR concentration for both (134.61) | −26.36 | −2.40 |
| HHS Region 1 | Linear PCR concentration for both (91.67) | −19.17 | +0.21 |

The two comparisons illustrate how eligibility and model rankings can depend on the forecast origin and observation dispersion. In 2017 the common-dispersion analysis re-estimates the calibration multipliers using fixed trajectories. The earlier-origin analysis refits the trajectories using the shorter training window.

## Reproduction

Use Julia 1.12.6 in the pinned profile environment. Set absolute paths `DEMOGRAPHY` and `WEATHER` to the pinned daily inputs. Set `TRAINING` and `TUNING` to the separate all-location baseline exports for 2013–2016 and 2017. Set `FITS` to the configured #432 fit outputs. Set `REPLAY_ROOT` to an existing empty scratch directory. The commands extract the two published recipes at their exact commits and run them against the model and scoring code used for the original experiment. The 2016 recipe filters the training export into retained and calibration weeks through 2015 and complete 2016 target score weeks. [Observation exports](../notes/pilot/pilot-geographic-holdouts.md#observation-files-for-fitting-and-tuning) · [Configured fit recipe](https://github.com/will-s-hart/rsv-seasonality/pull/432)

```sh
git fetch origin 4cf15f173af96c9009f6ae797942c4cb6f9320be 2885fa34735246c32d62655eea529cdc4f120713
git worktree add --detach "$REPLAY_ROOT/source" 6e95e31518a4534535db093591b65af12aad0b23
cd "$REPLAY_ROOT/source"

shell_recipe() {
  git show "$1" |
    awk '/^```sh$/ { show = 1; next } show && /^```$/ { exit } show { print }'
}

shell_recipe 4cf15f173af96c9009f6ae797942c4cb6f9320be:reports/2026-12-18_will_transfer_common_dispersion.md \
  > "$REPLAY_ROOT/common-dispersion.sh"
shell_recipe 2885fa34735246c32d62655eea529cdc4f120713:reports/2026-12-18_will_earlier_geographic_calibration.md \
  > "$REPLAY_ROOT/early-calibration.sh"

export DEMOGRAPHY WEATHER TRAINING TUNING FITS
OUTPUT="$REPLAY_ROOT/common-dispersion" bash "$REPLAY_ROOT/common-dispersion.sh"
export TRAINING_EXPORT="$TRAINING"
REPLAY="$REPLAY_ROOT/early-first" OUTPUT="$REPLAY_ROOT/scores-2016-first" \
  bash "$REPLAY_ROOT/early-calibration.sh"
sed -e 's/"JP-47" => "okinawa", "hhs1" => "hhs1"/"JP-01" => "hokkaido", "hhs5" => "hhs5"/' \
    -e 's/for target in JP-47 hhs1; do/for target in JP-01 hhs5; do/' \
    "$REPLAY_ROOT/early-calibration.sh" > "$REPLAY_ROOT/early-extension.sh"
REPLAY="$REPLAY_ROOT/early-extension" OUTPUT="$REPLAY_ROOT/scores-2016-extension" \
  bash "$REPLAY_ROOT/early-extension.sh"
```

The recipes write fit or score run records with input digests, paired totals and weekly log masses. Reaggregating the retained weekly masses reproduced all 39 available role-by-calibration totals from the two experiments to within `1e-10`. The run records confirm the earlier-origin maximum fit gradient was `7.86e-5` and the largest certified calibration gap in the 2017 US sensitivity was `5.88e-7` log units.
