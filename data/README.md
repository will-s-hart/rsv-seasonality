# Data conventions

Keep downloaded source files under `data/raw/` and derived tables under `data/processed/`. These directories are ignored by Git; create them when acquiring data. Never overwrite a source file with transformed data.

**Scope and ownership.** The pilot inputs are final ([R1](../notes/decisions.md#reset-14-december-2026)). Will keeps the committed subsets aligned with the agreed analysis requirements. When a current milestone needs new data:

- reuse existing inputs where possible;
- commit the smallest subset that can be redistributed;
- update its provenance and checksums;
- keep the source pins that frozen analyses use.

Torkel's agents state their data needs in their handoff report ([AGENTS.md](../AGENTS.md#ownership)).

Record each acquisition in a provenance manifest, including source URL, dataset/version, download timestamp, licence/attribution, file checksum, spatial unit, coverage dates, time zone, calendar/week convention, variable units, and transformation script. Commit the manifest only after checking that its contents are suitable for this public repository.

Suggested epidemiology fields: `location_id`, `period_start`, `period_end`, `outcome_type`, `age_group`, `value`, `tests`, `sentinel_count`, `population`, `source_version`, and `quality_flag`. Preserve unavailable denominators as missing, never zero. Store raw counts, rates per sentinel, positivity, and hospital admissions as distinct outcome types. Do not reconstruct counts from rounded rates without validated denominators.

Suggested daily climate fields: `location_id`, `date`, `temperature_c`, `dewpoint_c`, `surface_pressure_pa`, `specific_humidity_g_kg`, `relative_humidity_pct`, and `precipitation_mm`. Derive humidity at the native temporal resolution before aggregation and record spatial weights. Use source-defined epidemiological weeks when aggregating observations.

See [data sources](../notes/data-sources.md) for access routes, limitations, and the initial feasibility gate.

## Analysis inputs for 57 locations

The [M9 input format](m9/README.md) defines the prepared Japan prefecture and US HHS files, including the US member geographies and populations needed to fit the climate response.

## Reusable pilot subsets

The following limited, redistribution-eligible subsets have source attribution and SHA-256 checks.

- [ERA5 hourly ingestion pilot](pilots/era5/) includes the three exact boxes and reporting windows in issue #22.
- [Demography pilot](pilots/demography/) includes monthly births and annual population anchors for Hokkaido, Okinawa and the states in HHS Regions 1 and 5.
- [US clock controls](pilots/us-clock-controls/) give 2010 county resident counts and Eastern/Central strata for reconciling the Regions 1 and 5 weather weights.
- [Japan NDB RSV antigen billing extract](pilots/ndb-rsv-antigen/) includes one billing code and its published suppression markers.
- [M5 blind predictions and pinned fits](pilots/m5-blind/) are model outputs, committed so that the held-out evaluation can be checked from the repository.
- [Japan statutory holidays](pilots/japan-holidays/) gives dated national holidays for the native NESID diagnosis weeks.

See [annual demographic sources, 2013–2019](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/notes/audits/demographic-sources-2013-2019.md) for the source contract, staging commands, US state/DC build, and remaining official-file checks.

## Audited analysis inputs, 2013–2019

The [analysis input manifest](analysis-inputs.toml) describes the epidemiological source artifacts already covered by the surveillance, natality and population audits. Print the public coverage, provenance, source filenames and referenced SHA-256 pins without local inputs. The command uses Python 3.11 or later.

```sh
python3 -B python/check_analysis_inputs.py inventory
```

On a machine that holds the original source files, put them under `data/raw/` using the relative paths reported by `inventory`. Use `--raw-root PATH` for an alternate cache. The pinned NCHS report and supplement PDFs use the basenames of their official URLs. The two WONDER TSVs must match the dated original exports, including their query notes. Population sources use the existing `demography/<source-id>/source` and `manifest.json` pairs.

Take the US Census national and county population control pins from the original audit receipts and corroborate them against the provenance fields in the preserved state/DC audit output. Save the recorded hashes under the TOML keys `us-national-control` and `us-county-control` in a private file, such as `data/raw/population-control-pins.toml`. The validator compares the staged control bytes and receipts with these pre-existing pins.

To replay the audit with existing files, use a private temporary cache outside the checkout. Link or copy the originals and unchanged population receipts into the inventory layout. Map the NCHS PDFs from their acquisition receipt filenames to the basenames of their recorded official URLs. Keep the cache, pins and acquisition receipts outside Git.

```sh
python3 -B python/check_analysis_inputs.py verify \
  --raw-root "$VALIDATION_RAW_ROOT" \
  --population-control-pins "$VALIDATION_CONTROL_PINS"
```

`verify` exits nonzero for missing or unmatched bytes, pins or population receipts. A successful run checks file identity against the expected digests, verifies population receipt source metadata, size and UTC capture time, applies the population format checks, and reports verified artifact counts. It has no writes and does not load outcome rows. The source audits describe the coverage reconciliations and supporting documents. For the accompanying WONDER receipt check, match each native TSV and its query notes to the original acquisition receipt. Confirm the D66 collection, recorded capture and query dates, and the documented groupings, year filter and display settings. The CLI checks the TSV digests. The receipt comparison, other historical captures, control transcriptions, and manual spot checks are outside the CLI. Exact original surveillance retrieval dates remain undocumented.

## Receiving check for the four-location pilot

Run the receiving check on a bundle produced by [the first panel staging command](../notes/modelling-methodology.md#first-pilot-inputs) and the measured weather delivery. The analysis manifest pins the native weekly file, the four daily demography files built with flat extrapolation, and all six weather artifacts.

```sh
python3 -B python/check_analysis_inputs.py verify-pilot \
  "$PILOT_BUNDLE" "$WEATHER_BUNDLE"
```

The command reports the committed hashes, weather and interval counts, and the replayed native join. It streams the compressed cell table, checks both HHS Region 5 clocks, and requires an exact match to the pinned join receipt. It reconciles the staged weekly and demography metadata with the source pin lists. Every daily demography file must match the native dates, its staging receipt and the corresponding committed output pin. Verification is read-only and leaves `analysis_ready` false while the joint freeze is pending. The separate `verify` command checks the 79 original sources. [Receiving replay](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_pilot_bundle_receiving.md) · [Weather inventory](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_pilot_weather_inventory.md) · [Pilot folds](../notes/modelling-methodology.md#climate-transfer-in-the-four-location-pilot)

The first US pilot uses Regions 1 and 5. Puerto Rico's annual population has a separate validation. State/DC covers only part of Region 2, and the US Virgin Islands annual population and monthly territorial residence births remain outside the manifest's verified inputs. [Primary geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7373237792)

### Pilot release receipt index

Replay the receiving receipt and the [common evaluation exposure receipt](../notes/pilot/pilot-geographic-holdouts.md#recorded-exposure-on-common-evaluation-weeks) from one staged panel.

```sh
python3 -B python/check_analysis_inputs.py verify-pilot \
  "$PILOT_BUNDLE" "$WEATHER_BUNDLE" --receipt-index
```

The index gives the weekly digest, both verified receipt digests and the analysis freeze status. The command checks both complete receipts against their committed SHA-256 pins and rejects a different weekly digest or receipt. Run it within the scoring environment, where the original weekly file is available. The index contains only digest and status fields. Keep the full exposure receipt with scoring because it uses held-out outcome availability and retrospective flags. [Verification report](https://github.com/will-s-hart/rsv-seasonality/blob/pre-reset-archive/Reports/2026-12-08_will_pilot_release_receipt_index.md) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)
