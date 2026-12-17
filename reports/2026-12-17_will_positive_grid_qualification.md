# Gradient qualification in the synthetic positive control

All four draws excluded from the primary analysis in [#441](https://github.com/will-s-hart/rsv-seasonality/pull/441) had a gradient-qualified setting with the highest recorded two-country tuning gain. When the ranking uses the three settings that met the `1e-4` cutoff in those draws, each tuning winner clears zero, with gains of +0.168 to +2.874 log units. The four winners beat both simple models on tuning scores in 13 of 16 location comparisons and on response error in 14 of 16.

This sensitivity advances the [M3 promotion proposal](https://github.com/will-s-hart/rsv-seasonality/issues/425) by checking how the complete-grid requirement affects the paired synthetic evidence. It uses the ten existing four-unit synthetic draws and stops at analysis of their saved endpoints. The primary result still requires all six fits to meet the gradient cutoff.

| Draw | Flagged width / L2 | Flagged gradient | Highest qualified width / L2 | Two-country tuning gain | Location tuning wins | Location recovery wins |
| ---: | --- | ---: | --- | ---: | ---: | ---: |
| 2 | 4 / 1 | 1.046e-4 | 4 / 0.1 | +0.168 | 4/4 | 4/4 |
| 5 | 4 / 1 | 1.603e-4 | 4 / 0.1 | +2.101 | 3/4 | 4/4 |
| 8 | 4 / 1 | 2.541e-4 | 4 / 0.1 | +2.874 | 4/4 | 4/4 |
| 9 | 4 / 0.1 | 1.353e-4 | 2 / 1 | +2.552 | 2/4 | 2/4 |

Across the ten draws, this sensitivity gives 33 of 40 tuning wins and 35 of 40 recovery wins, using the same 52 complete tuning weeks and 1,461 training-weather days per location as the primary analysis. Draw 9 reinforces the distinction between the two criteria. The tuning winner clears zero in both countries and has lower centred response RMSE than both simple models in two locations. The result agrees with the separately reported draw-9 continuation. The sensitivity ranks the saved endpoints. A new optimisation of a flagged setting could change that ranking. [Primary synthetic analysis](2026-12-17_will_positive_grid_summary.md) · [Draw-9 continuation](https://github.com/will-s-hart/rsv-seasonality/blob/210ee0c8d953c5a76eccaa51f9059fbb7db37284/reports/2026-12-17_will_four_unit_draw9_convergence.md)

## Reproduction

Use the [paired summary inputs and replay](2026-12-17_will_positive_grid_summary.md#reproduction) from #441. Save the Julia code below as `QUALIFICATION_REPLAY` and run it with the same inputs from the repository root. Set `NEW_SUMMARY_DIR` to an empty directory.

```sh
julia --startup-file=no --threads=1 --project=environments/pilot-profile "$QUALIFICATION_REPLAY" \
  "$SUMMARY_REPLAY" "$FIXED_DRAW_1" "$FIXED_DRAWS_2_TO_7" "$FIXED_DRAWS_8_TO_10" \
  "$GRID_DRAWS_1_TO_3" "$GRID_DRAWS_4_TO_6" "$GRID_LATER_DRAWS" "$NEW_SUMMARY_DIR"
```

```julia
summary_replay = abspath(popfirst!(ARGS))
include(summary_replay)

function qualification_sensitivity(rows)
    observed = map(rows) do row
        @assert row.complete && qualified(row.harmonic) && qualified(row.linear)
        eligible = findall(qualified, row.candidates)
        @assert length(eligible) >= 3
        winner = eligible[argmax(row.joint[eligible])]
        model = row.candidates[winner]
        (; row.draw, eligible=length(eligible), setting=RECOVERY_GRID[winner], gain=row.joint[winner],
           same_winner=winner == argmax(row.joint), tuning=count(>(0), row.gains[winner]),
           recovery=count(model.rmse .< min.(row.harmonic.rmse, row.linear.rmse)))
    end
    for row in observed
        println(row)
    end
    for subset in (filter(row -> row.eligible == 3, observed), observed)
        println((draws=length(subset), positive=count(row -> row.gain > 0, subset),
                 unchanged=count(row -> row.same_winner, subset), tuning=sum(row -> row.tuning, subset),
                 recovery=sum(row -> row.recovery, subset)))
    end
end

qualification_sensitivity(results)
```

Run: 2026-12-17 10:00
