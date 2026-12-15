# Demography inputs for Hokkaido, Okinawa and HHS Regions 1 and 5

These four CSVs can be passed directly to `scripts/build_daily_demography.jl`.
They retain the annual resident-population anchors and monthly birth counts
for 2013–2019 for the two Japan pilot prefectures and the 12 states in the
first US panel. [US panel decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792)

| Files | Coverage | Checks |
| --- | --- | --- |
| `jp-population.csv`, `jp-births.csv` | 14 October 1 population anchors and 168 monthly observations for Hokkaido and Okinawa | All 11 population and 14 natality downloads matched existing SHA-256 pins. The full panels passed the 329 prefecture-year population and annual birth controls and 3,948 prefecture-month checks. |
| `us-population.csv` | 84 July 1 population anchors for the Region 1 and 5 states | The official Census state CSV matched the existing pin. All 357 state/DC anchors reconciled with freshly downloaded county and national controls. Their observed digests are in the population CSV. |
| `us-births.csv` | 1,008 monthly observations for the Region 1 and 5 states | The fresh CDC WONDER series supplied 4,284 state/DC-months. Subtotals matched all 357 annual state/DC and 84 national monthly counts from the 14 pinned NCHS reports and supplements. |

The source tables were accessed on 3 December 2026. The Japan counts use
resident population of all nationalities and the Japanese vital-events
birth series by child's address. The US counts use resident population and
births occurring in the 50 states and DC by mother's state of residence.
The subset preserves the upstream counts and scope. [Population audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/demographic-sources-2013-2019.md) ·
[Natality audit](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/natality-sources-2013-2019.md)

Source for the Japan extracts is the Statistics Bureau of Japan and MHLW
via e-Stat, as listed in the [population](../../demographic-sources.toml)
and [natality](../../natality-sources.toml) source manifests. The project
selected locations and normalized the tables. [e-Stat reuse terms](https://www.e-stat.go.jp/en/terms-of-use)

Source for the US extracts is the US Census Bureau's 2010–2020 State
Characteristics Intercensal Estimates and CDC/NCHS National Vital Statistics
System, Natality on CDC WONDER (Natality Records 2007–2025, accessed 3 December
2026). The D66 requests used births for all characteristics, 2013–2019,
grouped by State, Year, Month and separately by Year, Month. Show Totals was on,
and zero and suppressed rows were off. The native exports' SHA-256 values were
`554cd3313bd6cde2e983800be60265dc95dc8ecc0fbf2cbf2e69f88f647e7714` (state/DC)
and `967676ffbec57d801e8e01e7bc9ae4132b3bd62fea91182ced1dbee623c98032` (national).
These capture hashes identify the fresh export vintage. The manifest retains
the earlier archival pins. [Census citation policy](https://www.census.gov/about/policies/citation.html) ·
[WONDER collection](https://wonder.cdc.gov/natality-current.html) ·
[WONDER terms](https://wonder.cdc.gov/datause.html)

Verify the subset from the repo root with
`(cd data/pilots/demography && sha256sum -c SHA256SUMS)`.
To rebuild the subset, follow the linked audits to produce the normalized
tables. Select `JP-01`, `JP-47` or the state IDs in the adapter's `hhs1`
and `hhs5` presets. For births, select the corresponding two-digit codes
and retain month rows. Keep the original CSV headers.

For example, build the HHS Region 1 daily series on the source calendar:

```sh
julia --startup-file=no --project=. scripts/build_daily_demography.jl \
  --population data/pilots/demography/us-population.csv \
  --births data/pilots/demography/us-births.csv \
  --locations hhs1 --start 2012-12-30 --end 2019-12-28 \
  --burn-in flat --output data/processed/renewal-demography/hhs1.csv
```

The example uses the flat population extension and the adapter's boundary
year birth rates for December 2012. Pass `--opening-2012
data/pilots/demography/opening-2012.csv` to use the verified opening inputs below.
The final model start and run-in are scientific design choices.

## December 2012 opening inputs

[`opening-2012.csv`](opening-2012.csv) contains the two Japan prefectures and twelve US states in the pilot. Each row gives the official July 1 (US) or October 1 (Japan) 2012 resident anchor, expressed in persons, and the published December birth count. With `--opening-2012`, the adapter interpolates from the 2012 anchor to the 2013 anchor and uses the December 2012 total for the corresponding daily birth rate. The input digest, December source month and additional population reference date appear in the output sidecar. Earlier months still use the boundary-year birth rule. [Source pins](opening-2012-sources.toml) · [Opening-date replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/daily-demography-committed-pilot.md#december-2012-opening-replay)

To rebuild the Japan rows, take all-resident, both-sex totals from Population Estimates Table 10 and multiply the published thousands by 1,000. Use the total-sex December entries from final Vital Statistics Volume 2 Table 2. Check the prefecture population totals against Table 4, the national control in Table 2, and the monthly births against both the annual Table 4.3 and the two prefecture archival tables. The Japanese vital events have the same coverage as the baseline natality extract. [Japan population workflow](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/demographic-sources-2013-2019.md) · [Natality scope](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/natality-sources-2013-2019.md) · [e-Stat reuse terms](https://www.e-stat.go.jp/en/terms-of-use)

For the US, sum every age and race category of `POPESTIMATE2012` after selecting all sexes and Hispanic origins (`SEX=0`, `ORIGIN=0`). Reconcile each state/DC total to the county file's `YEAR=4` entries and check the national total. Query D66 for 2012 with the same grouping and options as the baseline and export TSV. Use the December state rows from `stage_us_natality.py` after checking the 12 national months and 51 state/DC annual rows against the NCHS tables. Captured TSV digests identify these specific exports. Fresh captures include their own query timestamp. [Census county layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2020/intercensal/county/CC-EST2020INT-AGESEX.pdf) · [Census citation policy](https://www.census.gov/about/policies/citation.html) · [WONDER terms](https://wonder.cdc.gov/datause.html)
