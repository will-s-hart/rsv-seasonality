# Pediatric site denominators in the archived Japan IDWR weekly tables

The archived preliminary Japan IDWR tables for 2013–2019 identify a single pediatric rate denominator in 17,154 of 17,155 prefecture-weeks. One Hokkaido row permits two values. Seven of the 730 weeks in the two pilot prefectures imply a smaller denominator than the final annual workbooks. These comparisons provide an exposure sensitivity for work that uses archived notifications. [Preliminary source archive and byte pins](https://github.com/will-s-hart/rsv-seasonality/blob/998f0347579cca8c3fcfcbf3237ad0a172b73e9a/data/japan-idwr-preliminary-2013-2019.csv) · [Final NESID source audit](surveillance-audit-2013-2019.md#final-annual-tables-checked)

## Method and source versions

The public preliminary CSV pairs report counts with rounded reports per site. Use the nine other diseases in the NIID pediatric network as controls for RSV. For each positive candidate site count $s$, the reported count $c$ and displayed rate in hundredths $r$ require $(2r-1)s \le 200c \le (2r+1)s$. Both endpoints allow exact-half ties. Trailing zeros can be omitted in the CSV. A pair of dashes provides no constraint. Intersect the nine intervals by area and diagnosis week. For the national row also intersect with the range of sums across all 47 prefectures. Verify each national control count against the corresponding sum of prefecture reports. [NIID pediatric network definitions, pp. 8 and 11](https://id-info.jihs.go.jp/surveillance/idss/nesid-program-summary/nesid_en.pdf#page=8) · [MHLW September 2013 circular, sections 2 and 5](https://www.mhlw.go.jp/web/t_doc?dataId=00tb9642&dataType=1)

The replay uses 365 public preliminary CSVs downloaded on 6 December 2026. All match the original 3 December archive manifest. The table captions and compilation dates agree with the manifest. Archive posting dates come from that manifest's prior replay of the source pages. The final comparator is the seven pinned Table 14-1 workbooks, pediatric sentinel tab. The downloaded February 2018 NIID program guide has SHA-256 `b3876889164e3ff9f7321fe02f1a1db2c0f1070ecea0b059255bf45ecc12761a`. The source materials remain in the local data cache under the publisher's reuse terms. [Archive source manifest](https://github.com/will-s-hart/rsv-seasonality/blob/998f0347579cca8c3fcfcbf3237ad0a172b73e9a/data/japan-idwr-preliminary-2013-2019.csv) · [Final workbook pins](../../scripts/surveillance_sources.sha256) · [JIHS reuse terms](https://id-info.jihs.go.jp/usage-contract.html)

The RSV column is held out of the reconstruction. Every published numeric RSV rate in the archived CSVs is compatible with the reconstructed interval and its associated reported count. That check covers 4,514 prefecture rates and 97 national rates. The shared pediatric network gives a basis for applying the inferred denominator to the earlier weeks with blank RSV rates. Direct evidence of RSV testing, site-specific participation, or catchment would require separate records.

## Matches to final Table 14-1

| Area | Area-weeks | Unique denominator | Final outside interval, smaller archive value | Final outside interval, larger archive value |
| --- | ---: | ---: | ---: | ---: |
| Hokkaido | 365 | 364 | 3 | 0 |
| Okinawa | 365 | 365 | 4 | 0 |
| All 47 prefectures | 17,155 | 17,154 | 1,141 | 12 |
| National total using prefecture-sum and national-rate constraints | 365 | 364 | 351 | 0 |

In Hokkaido, the smaller archived counts are 142 vs 143 for 2013 W02, 139 vs 141 for 2018 W16 and 138 vs 140 for 2018 W32. In Okinawa, they are 33 vs 34 for 2016 W11, 2016 W12 and 2019 W39, and 32 vs 34 for 2018 W28. In 2019 W01 Hokkaido permits 134–135 and the final value is 134. The national range that week is 3,037–3,038 and the final value is 3,039. Elsewhere both the prefecture and national results identify single values.

Both pilot prefectures have matching denominators at the two crossing weeks and at the five complete weeks whose recorded posting dates fall after the respective 2016, 2017 or 2019 cutoff. The national denominator differs between vintages in four of the five late weeks, including 2017 W52, when the archived value is 3,063 and the final value is 3,124. A cutoff based on dates of diagnosis serves the retrospective analysis. An as-of sensitivity also needs a release-date policy, archived counts paired with their derived denominators, and a rule for the bounded row. Exact first-posted bytes and intervening revisions remain unresolved. [Cutoff decision](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [Preliminary posting-date replay](https://github.com/will-s-hart/rsv-seasonality/pull/56)

## Replay

Save the immutable [archive manifest](https://github.com/will-s-hart/rsv-seasonality/blob/998f0347579cca8c3fcfcbf3237ad0a172b73e9a/data/japan-idwr-preliminary-2013-2019.csv) locally. Its SHA-256 is `6317548a90841ea8a320fa81b523268dd8e164d3bba648c28496a74a10949496`. Save the manifest's `csv_url` files as `YYYY-Www.csv` under the preliminary directory. Put the original final workbooks under the final input directory. The script verifies the weekly CSV and final Table 14-1 digests and prints one row per area-week. Code `00` denotes the national row. [Final source retrieval](surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python -B scripts/check_japan_preliminary_sentinel_sites.py \
  /path/to/preliminary-csvs /path/to/final-workbooks /path/to/archive-manifest.csv
```

Two replays emitted the same 17,520 rows and file digest `d0a128ad5b09f3756df9d49a633cc9ec52feff03159decfef15fcba09d527b0a`. An independent exact-fraction enumeration reproduced all compatible intervals, matched the original final workbook cells, and checked the 4,611 published RSV rates.
