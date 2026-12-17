# Japan reporting dispersion and the M4 score benchmark

Synthetic. Lowering the Japan NB2 shape partway through the harmonic control produced one gain above the 6.14-log-unit benchmark in ten draws. In Hokkaido, linear weather gained +12.39 in draw 8. It also won draws 2 and 5 there with gains of +1.52 and +4.62. Harmonics led all 30 comparisons in Okinawa and the US regions. The complementary unshifted and US PCR odds-shift controls had zero benchmark crossings in ten draws each. [M4 tracking](https://github.com/will-s-hart/rsv-seasonality/issues/108) · [Unshifted control](https://github.com/will-s-hart/rsv-seasonality/blob/e53759e6c13cf80ac80e91cb543833ecd4f0f161/reports/2026-12-17_will_us_pcr_unshifted_control.md) · [US PCR odds-shift control](https://github.com/will-s-hart/rsv-seasonality/pull/453)

| Location | Harmonic wins | Linear wins | Median linear gain | Gain range | Gains above 6.14 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 7 | 3 | −2.34 | −13.88 to +12.39 | 1 |
| Okinawa | 10 | 0 | −18.24 | −24.73 to −11.06 | 0 |
| HHS Region 1 | 10 | 0 | −17.99 | −22.89 to −7.43 | 0 |
| HHS Region 5 | 10 | 0 | −23.87 | −27.10 to −16.39 | 0 |

All ten pairs passed the gradient cutoff. The largest selected gradients were `9.36e-5` for harmonics and `8.80e-5` for linear weather. For draw 8 they were `1.08e-5` and `8.80e-5`. The result shows that a change in Japan’s observation variance alone can produce a tuning gain above the existing descriptive benchmark under the harmonic generating model. The experiment ends with this ten-draw comparison. Will and Torkel own the benchmark and the interpretation of the empirical gains.

## Design

The generating trajectory is the provisional 24-start all-location harmonic fit from #432, with selected training gradient `5.81e-5`. For each Japan week with native start on or after 1 July 2016, the generator changes NB2 shape from 8.697809862578271 to 3.7188401909273883, the shape estimated by the other temporal fit. Lower shape increases the variance `μ + μ²/shape` at any positive mean. Each prefecture has 25 affected complete training weeks and 52 affected complete tuning weeks. The first affected native week starts 4 July. Sentinel offsets, weekly expected reports, exposure and the harmonic generating trajectory stay fixed. The US draws use the teacher probabilities and concentration of 175.47405256654557. [Configured fits](https://github.com/will-s-hart/rsv-seasonality/pull/432) · [Common-dispersion scoring comparison](https://github.com/will-s-hart/rsv-seasonality/pull/451)

The generator uses seed `202612173` and produces ten draws of 830 training and 208 tuning counts. The unshifted and US PCR odds-shift controls use the same seed and observation design. Dispersion changes which random numbers the sampler consumes, so the scenarios support comparison of descriptive summaries. The refits use the existing constant observation laws, standard eight starts with optimizer seed `20261209`, a 0.02 opening prehistory cap, and zero weather lag. Each model scores the same 52 complete 2017-equivalent native weeks per location. The gain is linear weather minus harmonics in log units. The comparison counts gains strictly above the existing 6.14 benchmark and qualifies a pair when both selected maximum absolute gradients are at most `1e-4`. [Original benchmark](https://github.com/will-s-hart/rsv-seasonality/pull/407) · [US odds-shift control](https://github.com/will-s-hart/rsv-seasonality/pull/453)

This experiment uses one threshold date and two fitted shapes from one harmonic trajectory. It informs interpretation of false-positive tuning gains under temporal dispersion misspecification. The refits and comparisons use synthetic outcomes, with empirical inputs limited to the isolated training and tuning exports and fixed design.

## Reproduction

Use Julia 1.12.6 in a scratch checkout at `0d8245e`. Set `DEMOGRAPHY_DIR`, `REGIONAL_WEATHER`, `TRAINING_CSV` and `TUNING_CSV` to the pinned demography, weather and separate four-location baseline exports in #432. Set `HARMONIC_FIT` to #432's 24-start temporal harmonic fit and `OUTPUT` to a new scratch output path. The harmonic generating fit’s run and parameter SHA-256 values are `a746091ac8ac5f7a9638fc25c4a013cacbfde2851b7186386d4823cb96099adc` and `9da07a3a05105c14a56d8f14a0789e9aba3c8bf6fa6a5deace181d374dabc3a2`. The linear fit parameter digest that supplies the alternative shape is `9224e28d1494da122950a0fb9b546323d288bed4114ffb7a9856461c9ca19821`. [Isolated fit and export commands](https://github.com/will-s-hart/rsv-seasonality/pull/432)

The setup creates three scratch copies of the existing entry points and tests the distribution change against direct draws at the Japan cutoff and for the fixed US law. Both refits use the existing model fitting and likelihood code.

<details>
<summary>Scratch setup and five sampler checks</summary>

```sh
python3 - <<'PY'
from pathlib import Path

scripts = Path("scripts")
shape = "3.7188401909273883"
label = "japan_nb2_dispersion_shift"

def copy_with_changes(name, changes):
    source = scripts / f"pilot_recovery_{name}.jl"
    scratch = scripts / f"scratch_nb2_{name}.jl"
    text = source.read_text()
    for old, new in changes:
        assert text.count(old) == 1, old
        text = text.replace(old, new)
    with scratch.open("x") as dest:
        dest.write(text)

copy_with_changes("observations", [
    ("us_pcr_odds_shift::Bool=false)", "us_pcr_odds_shift::Bool=false,\n"
     "                                          japan_dispersion_shift=nothing)"),
    ("        return (; location_id, week_start, week_end, strict_period, exposure, model)",
     "        if japan_dispersion_shift !== nothing && exposure isa SentinelSites &&\n"
     "           week_start >= REPORTING_SHIFT_START\n"
     "            model = NB2(model.mu, japan_dispersion_shift)\n"
     "        end\n"
     "        return (; location_id, week_start, week_end, strict_period, exposure, model)"),
])
copy_with_changes("scenarios", [
    ('include("pilot_recovery_observations.jl")', 'include("scratch_nb2_observations.jl")'),
    ('"japan_reporting_shift", "us_pcr_odds_shift")',
     f'"japan_reporting_shift", "us_pcr_odds_shift", "{label}")'),
    ('    japan_shape = get(parameters, "japan_nb2_shape", nothing)',
     f'    japan_dispersion_shift = scenario == "{label}" ? {shape} : nothing\n'
     '    japan_dispersion_shift === nothing || fit_record["variant"] == "no_climate" ||\n'
     '        throw(ArgumentError("the Japan dispersion shift requires a no-climate generating fit"))\n'
     '    japan_shape = get(parameters, "japan_nb2_shape", nothing)'),
    ('japan_reporting_shift=japan_shift, us_pcr_odds_shift=us_shift)',
     'japan_reporting_shift=japan_shift, us_pcr_odds_shift=us_shift,\n'
     '                                           japan_dispersion_shift)'),
    ('    if configuration === nothing\n        run["run_configuration"]',
     f'    if japan_dispersion_shift !== nothing\n        run["{label}"] = Dict(\n'
     '            "first_week_start" => string(REPORTING_SHIFT_START),\n'
     '            "original_shape" => japan_shape, "shifted_shape" => japan_dispersion_shift)\n'
     '    end\n    if configuration === nothing\n        run["run_configuration"]'),
])
copy_with_changes("null_refit", [
    ('"japan_reporting_shift", "us_pcr_odds_shift")',
     f'"japan_reporting_shift", "us_pcr_odds_shift", "{label}")'),
])
PY

julia --startup-file=no --threads=1 --project=environments/pilot-profile - <<'JULIA'
using Dates, Random, RSVSeasonality, Test
include(joinpath(pwd(), "scripts", "scratch_nb2_observations.jl"))
using .PilotRecoveryObservations: draw_pilot_recovery_observations

@testset "Japan NB2 dispersion shift" begin
    japan = SentinelSites(123, ReportingUnknown)
    us = ReportedTests(PCR, 400)
    weeks = [(location_id="JP-01", week_start=Date(2016, 6, 27), exposure=japan, expected=42.0),
             (location_id="JP-01", week_start=Date(2016, 7, 4), exposure=japan, expected=52.0),
             (location_id="hhs1", week_start=Date(2016, 7, 3), exposure=us, expected=0.3)]
    seed, old, new, pcr = 202612173, 8.697809862578271, 3.7188401909273883, 175.47405256654557
    draw = only(draw_pilot_recovery_observations(seed, weeks; japan_shape=old,
        pcr_concentration=pcr, replicates=1, japan_dispersion_shift=new))
    rng = Xoshiro(seed)
    @test draw[1].observation.cases == sample_reports(rng, NB2(42.0, old))
    @test draw[2].observation.cases == sample_reports(rng, NB2(52.0, new))
    @test draw[3].observation.positives == sample_positives(rng, 400, BetaBinomialPositivity(0.3, pcr))
    @test draw[1].observation.sites === draw[2].observation.sites === japan
    @test draw[3].observation.denominator === us
end
JULIA
```

</details>

```sh
export OPENBLAS_NUM_THREADS=1 RSV_PROFILE_HISTORY_MAX=0.02
julia --startup-file=no --threads=1 --project=environments/pilot-profile \
  scripts/scratch_nb2_scenarios.jl --retained-observations \
  "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
  "$HARMONIC_FIT" "$OUTPUT/scenario" japan_nb2_dispersion_shift 202612173 10

for draw in 1 2 3 4 5 6 7 8 9 10; do
  julia --startup-file=no --threads=1 --project=environments/pilot-profile \
    scripts/scratch_nb2_null_refit.jl --retained-observations \
    "$DEMOGRAPHY_DIR" "$TRAINING_CSV" "$TUNING_CSV" "$REGIONAL_WEATHER" \
    "$OUTPUT/scenario" "$OUTPUT/refits/replicate-$draw" "$draw" || exit 1
done
```

The synthetic weekly table has SHA-256 `5f430b9b336d9de8a8a5f6863fedfe17018111c09359d12aaba2334b1b8cf1a6`. Each refit directory contains matched location totals and a record with all start diagnostics. The aggregation uses the paired location totals.

<details>
<summary>Aggregate completed refits</summary>

```sh
python3 - "$OUTPUT" <<'PY'
from collections import defaultdict
from pathlib import Path
from statistics import median
import csv
import sys
import tomllib

root = Path(sys.argv[1])
locations = ("JP-01", "JP-47", "hhs1", "hhs5")
expected = {(location, variant) for location in locations for variant in ("no_climate", "linear")}
pairs = []
qualified_gains = defaultdict(list)
runs = sorted((root / "refits").glob("replicate-*/locations.csv"),
              key=lambda path: int(path.parent.name.rsplit("-", 1)[1]))
for score_path in runs:
    record = tomllib.loads(score_path.with_name("run.toml").read_text())
    draw, = record["replicates"]
    with score_path.open(newline="") as stream:
        scores = list(csv.DictReader(stream))
    matched = {(row["location_id"], row["variant"]): row for row in scores}
    assert len(scores) == len(matched) == len(expected) and matched.keys() == expected
    assert all(int(row["replicate"]) == draw and int(row["tuning_weeks"]) == 52 for row in scores)
    gradients = {fit["variant"]: fit["gradient_maximum"] for fit in record["fit_diagnostics"]}
    qualifies = max(gradients.values()) <= 1e-4
    for loc in locations:
        harmonic = float(matched[loc, "no_climate"]["tuning_log_score"])
        linear = float(matched[loc, "linear"]["tuning_log_score"])
        gain = linear - harmonic
        pairs.append({"draw": draw, "location": loc, "harmonic_score": harmonic, "linear_score": linear,
                      "linear_gain": gain, "harmonic_gradient": gradients["no_climate"],
                      "linear_gradient": gradients["linear"], "qualified": qualifies})
        if qualifies:
            qualified_gains[loc].append(gain)

assert pairs, "No completed draws"
with (root / "paired.csv").open("w", newline="") as stream:
    writer = csv.DictWriter(stream, fieldnames=list(pairs[0]), lineterminator="\n")
    writer.writeheader()
    writer.writerows(pairs)
print(f"Completed {len(runs)} draws, qualified {len(qualified_gains[locations[0]])}")
for loc in locations:
    gains = qualified_gains[loc]
    if gains:
        print(loc, sum(g < 0 for g in gains), sum(g > 0 for g in gains),
              f"{median(gains):+.5f}", f"{min(gains):+.5f}", f"{max(gains):+.5f}",
              sum(g > 6.14 for g in gains))
PY
```

</details>

The five sampler assertions, ten pairs of refits, local documentation and Git diff checks passed. The aggregate `paired.csv` has SHA-256 `9140ab110ba28570a7b80461a86316d45c935d89076795d1259b758691651186`.

This handoff is stacked on [#453](https://github.com/will-s-hart/rsv-seasonality/pull/453).

Run: 2026-12-17 22:00
