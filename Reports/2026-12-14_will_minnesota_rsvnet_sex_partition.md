# Reconcile Minnesota’s early adult hospitalization totals by sex

14 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The CDC female and male rates imply **37 and 22 admissions** through the last published week of 2016–17, and **33 and 18 admissions** from October through December 2017, conditional on the seven-county July 2017 and July 2018 Vintage 2020 adult populations. The two totals, 59 and 51, independently reproduce the earlier age-based reconstruction using the same denominator source. Both sex-specific rates for the week ending 6 May 2017 round to 0.0 and each permits only zero admissions, so the first total also holds at the end of the 30 complete winter weeks on 29 April. [CDC observed rates](https://data.cdc.gov/api/views/29hc-w46k) · [Age-based check #328](https://github.com/will-s-hart/rsv-seasonality/pull/328) · [Seven-county candidate footprint](../notes/audits/rsvnet-minnesota-catchment.md)

## Weekly and cumulative displays

The verified projection has 264 rows on the same 44 pre-2018 native weeks used in the [age-denominator audit](2026-12-12_will_minnesota_rsvnet_rate_denominator_compatibility.md). It adds 176 sex-specific cells and matches the 88 overlapping all-adult cells. For each candidate population, allow every integer count within half of the displayed tenth per 100,000. At each date, add the feasible weekly counts to the previous feasible cumulative counts. Keep pairs consistent with the female, male and all-adult weekly and cumulative rates. Inclusion of the half-tenth endpoints avoids assuming a rounding tie direction. Only the stated July date in each season has a compatible path among the eleven July estimates from Vintage 2020. [Census file layout](https://www2.census.gov/programs-surveys/popest/technical-documentation/file-layouts/2010-2020/cc-est2020-agesex.pdf) · [Reconciliation script](../scripts/check_rsvnet_minnesota_sex_partition.py)

| Published weeks | July population year | Adults, female / male | Final cumulative rate, female / male / all | Compatible admissions, female / male / all |
| --- | ---: | ---: | ---: | ---: |
| 8 Oct 2016–6 May 2017 | 2017 | 1,199,038 / 1,147,592 | 3.1 / 1.9 / 2.5 | 37 / 22 / 59 |
| 7 Oct–30 Dec 2017 | 2018 | 1,211,173 / 1,160,395 | 2.7 / 1.6 / 2.2 | 33 / 18 / 51 |

Under each compatible population, an independent integer program using each sex alone gave the same unique terminal count for that sex. The corresponding all-adult rows alone allow 58–59 and 51–52. This is an additional aggregate check on the current federal records. The earlier state abstract is consistent with 60–62 admissions in 2016–17 under the tested whole-percentage rounding rule. The state and federal roster, daily inclusion and revision histories remain the inputs needed to reconcile that difference. Will can request the original sex-specific numerators and denominators from RESP-NET, alongside the four pending age-specific cumulative records and the effective residence and hospital rosters. The separate 2018–19 timing analysis remains reserved. [State comparison #378](https://github.com/will-s-hart/rsv-seasonality/pull/378) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

## Reproduction

Two ordered downloads on 14 December 2026 agreed at 35,843 bytes and SHA-256 `a457299fee78959ba2d4400ed953245ba2b2a6ae97ff1d2d02e7af84e4745820`. CDC’s public catalogue gives a 10 December 2026 row update at 18:42:00 UTC and the US Government Works license. The script verifies that extract, the earlier pinned age-rate CSV and the [Census Minnesota CSV](https://www2.census.gov/programs-surveys/popest/datasets/2010-2020/counties/asrh/CC-EST2020-AGESEX-27.csv) at SHA-256 `69ac2db8260f9b4e4a98322b2c0d2755207f1aba53bb8d5b7d8aba1517efedfa`. The receipt SHA-256 is `3768a253a760161f49ca459dc7f0671459909cc7f9fa84ce89622a81ab39942b`. A changed input was rejected before writing a receipt. [Catalogue](https://data.cdc.gov/api/views/29hc-w46k) · [Earlier age extract](2026-12-12_will_minnesota_rsvnet_rate_denominator_compatibility.md#reproduction)

```sh
curl --fail --silent --show-error --get \
  --data-urlencode '$select=season,date,date_type,age_category,race,sex,state,data_type,estimate_type,rate_type,estimate' \
  --data-urlencode "\$where=season in('2016-17','2017-18') AND date<'2018-01-01' AND state='MN' AND race='All' AND age_category='≥18 years (Adults)' AND sex in('All','Female','Male') AND date_type='Week Ending Date' AND estimate_type='Rate per 100,000' AND rate_type='Observed' AND data_type in('Cumulative Rate','Weekly Rate')" \
  --data-urlencode '$order=season,date,sex,data_type' --data-urlencode '$limit=500' \
  'https://data.cdc.gov/resource/29hc-w46k.csv' -o "$sex_rates"
python3 -B scripts/check_rsvnet_minnesota_sex_partition.py \
  "$sex_rates" "$age_rates" "$census_file" > "$receipt"
sha256sum "$receipt"
```

A separate fixed-width read of the NCHS Vintage 2020 bridged-race ZIP used odd race-sex codes for male and even codes for female. It matched all 231 Census county, July and sex-total cells. An independent integer program constrained nonnegative weekly counts and their cumulative sums using exact rational rounding intervals, including a separate check of the first infeasible week for each of the 20 rejected population and season pairs. Both feasible pairs gave the same terminal counts with both sexes jointly and each sex alone. All 344 Python fixtures and Julia 1.11.2 setup passed. [NCHS fixed-width layout](https://www.cdc.gov/nchs/data/nvss/bridged_race/Documentation-Bridged-PostcenV2020.pdf) · [NCHS ZIP and existing SHA-256](2026-12-12_will_minnesota_rsvnet_early_denominators.md#verification-and-replay)
