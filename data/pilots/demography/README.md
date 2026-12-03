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
The subset preserves the upstream counts and scope. [Population audit](../../../notes/demographic-sources-2013-2019.md) ·
[Natality audit](../../../notes/natality-sources-2013-2019.md)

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
year birth rates for December 2012. The final model start and run-in are
scientific design choices.
