# Daily demography for the two Japan pilot prefectures

2 December 2026. The Hokkaido and Okinawa series exercise the daily adapter on official inputs for the provisional ERA5 pilot footprints. The 2008-12-01 start matches the existing synthetic burn-in example. The run covers births through the 2019-12-29 end of the final diagnosis week, with a terminal population row for 2019-12-30. The 2008 opening is an illustrative extrapolation sensitivity. The four-location retrospective staging starts at each location’s native first observation week. [Climate pilot](../data-sources.md#proposed-japan-and-us-era5-acquisition-pilot) · [Renewal conventions](../modelling-methodology.md#daily-renewal-implementation).

The run fetched all 11 contracted Japan population files and all 14 Japan natality CSVs from e-Stat. Every file matched its existing SHA-256 pin. The annual population build reconciled 329 prefecture-years and the natality build validated 3,948 prefecture-months with 329 companion annual controls. The population counts cover all resident nationalities and sexes. The natality counts use the main Japanese vital-events-in-Japan series tabulated by the child's address. Retain this scope difference when interpreting the demographic inputs. [Population reconciliation](demographic-sources-2013-2019.md#official-reconciliation) · [Natality audit](natality-sources-2013-2019.md) · [Source manifests](../../data/README.md#audited-analysis-inputs-20132019).

| Prefecture | Date | Flat population | Linear population | Difference relative to flat |
| --- | --- | ---: | ---: | ---: |
| Hokkaido | 2008-12-01, illustrative burn-in start | 5,431,000 | 5,580,904 | +2.760% |
| Hokkaido | 2012-12-31, first source week start | 5,431,000 | 5,454,271 | +0.428% |
| Hokkaido | 2019-12-30, terminal day start | 5,259,000 | 5,250,616 | −0.159% |
| Okinawa | 2008-12-01, illustrative burn-in start | 1,415,000 | 1,385,986 | −2.050% |
| Okinawa | 2012-12-31, first source week start | 1,415,000 | 1,410,496 | −0.318% |
| Okinawa | 2019-12-30, terminal day start | 1,462,000 | 1,463,973 | +0.135% |

The two modes agree throughout the interval bounded by the first and last October 1 anchors, 2013-10-01 through 2019-10-01. They also agree on all 4,046 daily birth inputs for each prefecture. Births before 2013 use the same source calendar month's 2013 total divided by the number of days in the model month. The first and last partial months retain their full-month daily rate. Values before the audited anchors and natality coverage are model inputs constructed under stated assumptions. The replay measures input differences. It leaves their effect on fitted parameters unresolved.

### Reproduce the pilot

Build the processed Japan population and natality panels from the two [population](demographic-sources-2013-2019.md#reproduce-locally) and [natality](natality-sources-2013-2019.md#stage-and-validate-locally) source workflows. Then run the existing adapter from the repository root using Julia 1.10 or later. The replay used Julia 1.11.7.

```sh
for region in JP-01 JP-47; do
    for mode in flat linear; do
        julia --startup-file=no --project=. scripts/build_daily_demography.jl \
          --population data/processed/demography/jp-population.csv \
          --births data/processed/natality/japan-release/japan.csv \
          --locations "$region" --start 2008-12-01 --end 2019-12-29 \
          --burn-in "$mode" --output "data/processed/renewal-demography/$region-$mode.csv"
    done
done
```

The verified input digests were `a727b2f740f79e156622d4f88a8aa84446d5038b0fdb8cd0717ce7ea336f0119` for the processed population panel and `53418720e2a10ffa82d7a4d954f01cd7473b92517c521b4baf642452228174c2` for the natality panel. All four sidecars matched both input hashes and their respective output hashes. A separate rational-arithmetic calculation checked every daily population, birth rate and terminal row against the date grid and source tables.

The committed daily replay now covers the two Japan prefectures and HHS Regions 1 and 5 with an optional December 2012 demographic supplement. The staged pilot uses native first-week starts and the climate check requires seven earlier weather dates. Will and Torkel still need to select the empirical opening state and confirm its sensitivity to a longer history once continuous weather is verified. [Committed replay](daily-demography-committed-pilot.md) · [Pilot calendar](../modelling-methodology.md#first-pilot-inputs).
