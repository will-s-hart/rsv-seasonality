# Which populations fit Minnesota’s early published RSV-NET rates?

12 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/4b9c4571657c8db1273afcc1fd777b131b44bf2c) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

On the seven documented Twin Cities counties, July 2017 and July 2018 populations from NCHS Vintage 2020 are the only tested sets compatible with every checked **weekly** adult rate in 2016–17 and the pre-2018 portion of 2017–18, respectively. The matching population sets include 2,346,630 and 2,371,568 adults aged 18 and older. These are retrospective estimates published in September 2021. Two cumulative rows in each season fall outside the ordinary rounding interval under the corresponding population set. RESP-NET can confirm the applied source, denominator and cumulative calculation. [CDC rates](https://data.cdc.gov/api/views/29hc-w46k) · [NCHS Vintage 2020](https://www.cdc.gov/nchs/nvss/bridged_race/data_documentation.htm#Vintage2020) · [Seven-county footprint](../notes/audits/rsvnet-minnesota-catchment.md)

## Compare rates with integer admissions

I read 31 Saturdays from 8 October 2016 through 6 May 2017 and 13 from 7 October through 30 December 2017. The extract includes both observed weekly and cumulative rates per 100,000 in each of the 11 published Minnesota adult age groups, for all races and both sexes. This is a source-denominator check on the training and tuning calendar. The separate 29-week 2018–19 timing comparison remains reserved. [Coverage](../notes/audits/rsvnet-timing-support.md) · [Common-winter protocol](../notes/audits/rsvnet-common-winter-protocol.md)

For each candidate population and displayed rate, the replay asks whether any nonnegative integer admission count gives a rate within 0.05 of the printed value per 100,000. It includes both half-tenth endpoints so the result does not depend on tie direction. It also asks whether integer counts compatible with the displayed rate can sum across the published age groups within the same week. The nesting uses 18–49, 50–64 and 65+ within 18+, the decades within 18–49, and the 65–74, 75–84 and 85+ groups within 65+. Weekly and cumulative rows are checked individually and against their same-date age partitions. [Replay](../scripts/check_rsvnet_minnesota_rate_denominators.py)

| Candidate NCHS vintage and July date | Adults | 2016–17 incompatible weekly / cumulative rows | 2017–18 through December incompatible weekly / cumulative rows |
| --- | ---: | ---: | ---: |
| 2015, July 2015 | 2,298,251 | 28 / 78 | 29 / 50 |
| 2016, July 2016 | 2,317,076 | 11 / 77 | 21 / 38 |
| 2017, July 2016 | 2,323,804 | 11 / 77 | 22 / 38 |
| 2017, July 2017 | 2,354,757 | 1 / 27 | 12 / 29 |
| 2018, July 2017 | 2,347,409 | 1 / 15 | 12 / 30 |
| 2020, July 2017 | 2,346,630 | **0 / 2** | 13 / 30 |
| 2020, July 2018 | 2,371,568 | 19 / 91 | **0 / 2** |

Each rate field has 341 rows in 2016–17 and 143 in the 2017–18 prefix. Vintage 2020 has July 2010–2020 in the archive. The other nine July dates in that vintage each fail at least one weekly rate in both seasons. With the indicated Vintage 2020 denominator, all 44 weekly age partitions can be satisfied. The available-in-winter checks from the population release audit are July 2015 Vintage 2015 for 2016–17 and July 2016 Vintage 2016 for 2017–18. They fail 28 and 21 weekly rows, respectively. Population availability during the winter therefore gives a different answer from compatibility with the current retrospective rate release. [Historical population availability and source pins](2026-12-12_will_minnesota_rsvnet_early_denominators.md)

## Cumulative rows to send to RESP-NET

| Week ending | Adult age group | Displayed cumulative rate per 100,000 | Population in the weekly-compatible candidate |
| --- | --- | ---: | ---: |
| 28 January 2017 | 75 and older | 5.4 | 168,253 |
| 4 February 2017 | 65 and older | 3.9 | 415,598 |
| 30 December 2017 | 75 and older | 10.2 | 175,507 |
| 30 December 2017 | 85 and older | 17.9 | 55,560 |

The two 2016–17 rows fall on separate Saturdays and the two 2017–18 rows share a Saturday. These four failures are already present at the individual age-row level. For example, the rounding band of 17.85–17.95 per 100,000 at 55,560 residents contains neither nine nor ten admissions. Other denominator sets or publication calculations remain possible. The check does not establish the actual case counts or the agency’s effective county roster. Will can ask RESP-NET whether these weekly rates use the seven counties and the July of each season’s ending year from Vintage 2020, and seek the underlying numerator, denominator, rounding and revision details for the four cumulative rows. [Release catalogue](https://data.cdc.gov/api/views/29hc-w46k) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

## Reproduction

CDC’s catalogue reported a row update on 10 December 2026 at 18:42:00 UTC. Two ordered downloads on 12 December matched at 121,929 bytes and SHA-256 `0d4c959b3deabe9abb1a3097603247e03d36f6d3cb7b27ad3ca02766729ecbb2`. Retrieve the six ZIPs with the names and expected digests in the earlier population audit. The checker verifies each ZIP and the rate export. A separate `unzip` and AWK aggregation matched all 176 age-specific candidate population totals. An independent rational enumeration matched 15,488 rate checks and 1,408 date-by-rate-type age-partition checks. All 298 Python fixtures and 25 Julia 1.11.2 test sets passed. The checker rejected a changed rate file before parsing. The JSON receipt SHA-256 is `873b08f671ac817f9e1f34a2310662f6ec0ba10017a7d9c99d97ac45ed2a1260`. [NCHS ZIPs and SHA-256 values](2026-12-12_will_minnesota_rsvnet_early_denominators.md#verification-and-replay) · [Rate fixtures](../scripts/test_check_rsvnet_minnesota_rate_denominators.py)

```sh
curl --fail --silent --show-error --get \
  --data-urlencode '$select=season,date,date_type,age_category,race,sex,state,data_type,estimate_type,rate_type,estimate' \
  --data-urlencode "\$where=season in('2016-17','2017-18') AND date<'2018-01-01' AND state='MN' AND race='All' AND sex='All' AND date_type='Week Ending Date' AND estimate_type='Rate per 100,000' AND rate_type='Observed' AND data_type in('Cumulative Rate','Weekly Rate')" \
  --data-urlencode '$order=season,date,age_category,data_type' \
  --data-urlencode '$limit=2000' \
  'https://data.cdc.gov/resource/29hc-w46k.csv' -o "$source_directory/rates.csv"
python3 -B scripts/check_rsvnet_minnesota_rate_denominators.py \
  "$source_directory/rates.csv" "$source_directory" > "$receipt"
sha256sum "$receipt"
```
