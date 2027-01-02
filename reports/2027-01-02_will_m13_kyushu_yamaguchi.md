# Geographic prediction in simulated Kyushu and Yamaguchi

**Neither network supplied predictions for the eight omitted prefectures.**
The unsmoothed unconstrained training fit captured parts of the annual
cycle in Hiroshima and Ehime. It missed or shifted several peaks and
substantially overestimated an early 2013 peak in Ehime. It underestimated
the large peak in early 2014 there. Along a joint temperature and specific
humidity contrast, the fitted reproduction potential rose about 11% in
cold, dry conditions and 6% in hot, humid conditions relative to mean
weather. The generating rise was 20% at each reference point. The fitted
minimum lay on the warmer, more humid side of the reference mean. This
diagnostic describes one 2013–2016 training fit on retained locations.

This synthetic example advances geographic cross-validation for
[M13, done-when item 1](https://github.com/will-s-hart/rsv-seasonality/issues/663)
and asks whether the two models can predict recurring outbreaks in places
left out of fitting (part E). We used the preset Figures 2 and 3 draw with
a moderate non-monotonic climate response, location-specific transmission
fluctuations and weekly sampling variation. We omitted the seven Kyushu
prefectures and Yamaguchi together. This omission is separate from the 14
geographic groups and the full simulation study.

## Why predictions were unavailable

Forty-nine retained locations contributed to training through 2016 and
provided 2,548 eligible weeks for tuning in 2017. The procedure requires
qualifying fits at all four smoothing strengths, including both directions
for the monotonic model.

| Smoothing strength | Unconstrained | Monotonic increasing | Monotonic decreasing |
| ---: | --- | --- | --- |
| 0 | Qualified | Failed fit checks | Failed fit checks |
| 1 | Failed fit checks | Failed fit checks | Qualified |
| 10 | Qualified | Unfinished at cutoff | Qualified |
| 100 | Failed fit checks | Failed fit checks | Failed fit checks |

Four candidates qualified and seven completed and failed their fit checks.
For example, at strength 1 the unconstrained fit had a maximum absolute
derivative of 17.4 against a tolerance of 0.0001. At strength 100 the
unconstrained fit reached the upper bound for baseline transmission in
Shimane and failed the bound check. The increasing fit at strength 10 ran
for about 97 minutes until the cutoff and saved no completed checkpoint.
The completed failures already ruled out smoothing selection for both
models under the prescribed procedure, so neither reached a final refit.
The comparison was unavailable on this draw and gives no evidence about
which climate response predicts outbreaks better.

The partial export contains 260 complete weeks per prefecture, all with
simulated reports and none with predictions from either model. Of the 32
report-defined seasons, 30 lie within the comparison calendar. The
generating mean has two outbreaks in three of those 30 seasons. The
sampled reports have two outbreaks in four seasons and three outbreaks in
one. The first seasons in Kumamoto and Kagoshima start on 31 December 2012,
before the complete-week calendar. Both models' counts are unavailable
for every season.

## Reproduce

From source revision `7355af8`, use the staged 57-location M9 bundle
and fresh output directories. The simulation command uses seed
`202612311900`. The third command starts the prescribed omission from
scratch. The recorded partial export reused the eleven completed
candidate records at the cutoff.

```sh
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m13_figure_example.jl simulate "$M9_BUNDLE" "$DRAW_DIR"
julia --startup-file=no --project=environments/pilot-profile \
  scripts/m12_simulation_outbreaks.jl "$DRAW_DIR/simulation" figures-two-three "$COUNTS_DIR"
julia --startup-file=no --project=environments/pilot-profile --threads=12 \
  scripts/m13_geographic_fits.jl "$DRAW_DIR/simulation/figures-two-three" kyushu_yamaguchi "$FIT_DIR"
```

To reproduce the partial export without running the optimiser, use the
09:00 and 11:00 entries for this omission in the private artifact index.
Set `PREVIOUS` and `PARTIAL` to those folders and `CHECKPOINTS` to a
writable copy of the 09:00 checkpoints. Use a fresh `FIT_DIR`.

```sh
RSV_GEOGRAPHIC_REPLAY_ONLY=yes julia --startup-file=no \
  --project=environments/pilot-profile --threads=12 \
  "$PARTIAL/resume-unfinished.jl" \
  "$PREVIOUS/inputs/figures-two-three" "$FIT_DIR" "$CHECKPOINTS"
```

We checked the saved candidate records, weekly and seasonal tables, and
diagnostic plots for [#772](https://github.com/will-s-hart/rsv-seasonality/pull/772).
The work stopped at documenting the partial export. Main fits and the
full study await Methods approval.
