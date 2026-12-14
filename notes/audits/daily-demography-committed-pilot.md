# Daily demography from the committed pilot inputs

3 December 2026. We built the Hokkaido, Okinawa and US HHS Region 1 and 5 daily population and birth series from the [four committed CSVs](../../data/pilots/demography/) introduced in [#57](https://github.com/will-s-hart/rsv-seasonality/pull/57). This checks the complete US build with monthly births, which the earlier [Census population backcast](https://github.com/will-s-hart/rsv-seasonality/pull/54) could not run. The Japan results reproduce the earlier [prefecture check](https://github.com/will-s-hart/rsv-seasonality/pull/47).

The illustrative run-in starts on 1 December 2008. Japan's native surveillance interval runs from 31 December 2012 through 29 December 2019, and the US interval runs from 30 December 2012 through 28 December 2019. Both include 2,555 daily birth allocations and an additional terminal population day start. The calculation includes the source weeks retained for cutoff sensitivity. [Surveillance date bounds](../data-sources.md#era5-hourly-coverage-for-local-observation-weeks) · [Retrospective split](../modelling-methodology.md#retrospective-surveillance-cutoffs)

| Location | Population difference at illustrative run-in start | Difference at first source-week start | Difference at terminal day start | Share of all allocated births from repeated 2013 months |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | +2.760% | +0.428% | −0.159% | 38.93% |
| Okinawa | −2.050% | −0.318% | +0.135% | 38.17% |
| HHS Region 1 | −2.652% | −0.290% | +0.118% | 37.25% |
| HHS Region 5 | −1.457% | −0.159% | +0.083% | 37.24% |

The population differences are relative to flat extrapolation. Both modes give identical population from the first through the last annual anchor and identical daily birth allocations throughout. On each native surveillance interval the adapter allocates approximately 244,732 births in Hokkaido, 113,960 in Okinawa, 1,030,941 in Region 1 and 4,326,591 in Region 5. Before 2013 the adapter reuses the same calendar month's 2013 birth total and divides it by the number of days in the model month. The illustrative start therefore places over a third of the run's demographic inflow on repeated monthly inputs in every location. A start at the first source week would use the repeated December rate for one day in Japan and two days in the US. These figures inform the joint run-in choice. The effect on the empirical fit remains untested. [Demography convention](../modelling-methodology.md#daily-renewal-implementation)

All four extract hashes and the population rows' embedded source pins matched. The acquisition report documents the state population reconciliation with fresh Census controls and the reconciliation of the December 2026 D66 birth capture. The older WONDER archive keeps its separate pins. Japan births and resident population have different nationality coverage, and US residence-based counts leave NREVSS laboratory catchment unresolved. [Subset provenance and capture digests](../../data/pilots/demography/README.md) · [Source retrieval report](../../Reports/2026-12-03_codex_source_access.md) · [Natality sources](natality-sources-2013-2019.md)

## Reproduce the build

Run from the repository root with Julia 1.10 or later. The replay used Julia 1.11.2.

```sh
(cd data/pilots/demography && sha256sum -c SHA256SUMS)
for location in JP-01 JP-47 hhs1 hhs5; do
    case "$location" in
        JP-*) country=jp; end=2019-12-29 ;;
        *)    country=us; end=2019-12-28 ;;
    esac
    for mode in flat linear; do
        julia --startup-file=no --project=. scripts/build_daily_demography.jl \
            --population "data/pilots/demography/$country-population.csv" \
            --births "data/pilots/demography/$country-births.csv" \
            --locations "$location" --start 2008-12-01 --end "$end" \
            --burn-in "$mode" --output "data/processed/renewal-demography/$location-$mode.csv"
    done
done
```

An independent Python calculation using integer source counts and exact day fractions checked all 32,372 output rows and eight sidecars, including start and terminal dates, daily birth and population values, and the input and output SHA-256 digests. It recovered all source totals for complete months and checked the prorated days in the terminal partial months. The replay verified the committed extracts. The upstream acquisition is documented in PR #57.

## December 2012 opening replay

The 14-row [opening supplement](../../data/pilots/demography/opening-2012.csv) adds source-backed population interpolation and December birth rates at the native opening dates. With the option enabled, the choice of population extrapolation mode only affects dates before the 2012 anchor or after the last 2019 anchor. These runs start within the population interpolation interval at 31 December 2012 in Japan and 30 December 2012 in the US. [Source pins and reconstruction](../../data/pilots/demography/README.md#december-2012-opening-inputs)

| Location | Published December births | Opening population with 2012 anchor | Population change from earlier flat extension | Population change from earlier linear extension | Change in modeled births over the opening day or two |
| --- | ---: | ---: | ---: | ---: | ---: |
| Hokkaido | 3,168 | 5,452,770 | +0.4008% | −0.0275% | −1.45 |
| Okinawa | 1,438 | 1,410,496 | −0.3183% | 0.0000% | −1.16 |
| HHS Region 1 | 12,122 | 14,692,491 | −0.2769% | +0.0133% | +0.52 |
| HHS Region 5 | 50,767 | 52,190,388 | −0.1900% | −0.0307% | −102.52 |

Modeled births use the December total divided by 31. The largest adjustment was in Region 5, where the source-backed birth rate is about 51.26 fewer births per day for two days compared with the 2013 December proxy. The population differs until the first 2013 interpolation anchor, subject to the location's year-to-year counts. Population and daily births after their respective 2013 anchors and month boundary matched the previous values exactly in replay. Japan population anchors retain the published rounding to thousands, and the US anchors describe residents of the states. Lab catchment and clinical reporting similarly remain separate observation questions. [Pilot geography and capture terms](../../data/pilots/demography/)

To replay, use the command above with `--opening-2012 data/pilots/demography/opening-2012.csv`, the native opening date for each location, and a separate output path. The independent rational replay verified 20,448 output rows and eight sidecars across the four locations and both extrapolation modes. With the option omitted, all eight legacy output CSVs matched byte for byte. The checks establish the demographic input changes. Will and Torkel still need to choose an epidemiological opening state and assess whether it needs a longer weather and demographic run-in. [Opening-state diagnostic](https://github.com/will-s-hart/rsv-seasonality/pull/62)
