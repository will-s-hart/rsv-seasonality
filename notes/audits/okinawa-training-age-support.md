# What Okinawa’s training records say about age composition

The four Okinawa yearbooks report annual age totals for RSV notifications. The prefecture’s Table 3 and the final national NESID Table 12-1 agree on all 56 age-bin counts and all four annual totals. The prefectural weekly tables agree with the national all-age totals on all 209 native weeks. Together these records allow either sign for the summer-minus-autumn difference in the share under age two. [Okinawa yearbook archive](https://www.pref.okinawa.lg.jp/iryokenko/shippeikansensho/1005861/1018594/1018555/1006228.html) · [Final surveillance workbook audit](surveillance-audit-2013-2019.md#reproduce-the-tabulations)

## Reconciled counts and seasonal bounds

Use the Hokkaido replay’s 207 complete Monday–Sunday training diagnosis weeks. Assign each full week by its Thursday midpoint to winter (December–February), spring (March–May), summer (June–August) or autumn (September–November). The 2013 W01 and 2016 W52 crossing weeks contribute 8 and 2 all-age reports to their source-year totals, respectively. They stay available when reconciling the annual age margins and are outside the seasonal groups. [Hokkaido calendar convention](hokkaido-weekly-notification-age-mix.md#age-composition-on-complete-training-weeks) · [Complete local intervals](../modelling-methodology.md#retrospective-surveillance-cutoffs)

| Source year | All-age reports | Under-two reports | All-age reports on crossing weeks |
| --- | ---: | ---: | ---: |
| 2013 | 1,499 | 1,306 | 8 |
| 2014 | 1,370 | 1,223 | 0 |
| 2015 | 1,863 | 1,595 | 0 |
| 2016 | 1,679 | 1,496 | 2 |

For a season with `C` all-age reports in a year with `N` all-age and `A` under-two reports, its under-two count can range from `max(0, A − (N − C))` to `min(A, C)`. Pool the feasible endpoints across the four years, retaining the age total in each year. Any count inside each source-year interval can be filled with integer case assignments. The remaining age-bin totals can be placed within the selected under-two and older reports independently.

| Season | Complete weeks | All-age reports | Admissible under-two reports | Admissible share under two |
| --- | ---: | ---: | ---: | ---: |
| Winter | 51 | 549 | 0–549 | 0–100% |
| Spring | 52 | 2,412 | 1,621–2,412 | 67.21–100% |
| Summer | 52 | 2,951 | 2,160–2,951 | 73.20–100% |
| Autumn | 52 | 489 | 0–489 | 0–100% |

Minimize the pooled summer-minus-autumn share by filling autumn, then other weeks, then summer with the under-two reports available in each source year. Reverse the order to maximize it. Both allocations are feasible and give exact bounds of `−791/2951` and `1`, or **−26.80 to +100 percentage points**. These bounds use only the reconciled margins. A positive seasonal contrast like Hokkaido’s and a contrast in the opposite direction are both feasible. Weekly age-specific peaks and a pooled age-adjustment rule therefore need the Okinawa joint table. Age-specific ascertainment would also need age-specific testing or coverage evidence. [Hokkaido timing and transfer limits](hokkaido-weekly-notification-age-mix.md#timing-within-observed-age-groups)

### Bounds conditional on the recovered 2016 weeks

If the archived age assignments also apply to the final counts, fix all 14 age bins for 2016 W01–W09. The eight winter weeks and one spring week account for 21 of 183 reports aged two or older in the final 2016 margin. The summer-minus-autumn range tightens to **−26.09 to +100 percentage points** on the same complete weeks. Both signs remain feasible. All nine all-age totals agree across releases. The age assignments still need final-vintage verification. [Conditional calculation and limits](../../Reports/2026-12-08_will_okinawa_conditional_age_bounds.md)

## How to obtain the weekly age table

The official 2021 year-end workbook gives the relevant format. Its `ＲＳ` tab contains 52 numbered diagnosis weeks, the total, 14 age bins and a row-sum check. The 2021 workbook has archive SHA-256 `54a1b157de7698c263bc1f41db0ddac219fd9abcc8d65480733bd77095825b91`. The current archive index covers 2021–2025. The National Diet Library catalogue lists the prefecture’s 2013–2016 captures as available on site. [2021 source archive](https://www.pref.okinawa.jp/_res/projects/default_project/_page_/001/035/433/syuuho0352.zip) · [Prefectural archive index](https://www.pref.okinawa.jp/iryokenko/shippeikansensho/1005861/1035433.html) · [National Diet Library prefecture catalogue](https://warp.ndl.go.jp/waid/4761)

Archived prefectural indexes identify `syuuho2753.zip` for 2015 W53 and `syuuho2852.zip` for 2016 W52. Each year-end page labels its December data as a preliminary release. A separate yearbook index identifies `h27nepoushuhou.xlsx` as a weekly workbook published alongside the 2015 annual report. The files’ contents and the weekly age coverage remain unverified. Use these filenames in the request and ask for the revised or final table and any revision record. If the preliminary workbooks are recovered first, check their age row sums against their own edition’s all-age totals, then compare by native week with the reconciled final counts. Record the release comparison before using any age profile. [Provenance and retrieval checks](../../Reports/2026-12-07_will_okinawa_weekly_archive_provenance.md)

The prefectural yearbook forewords and the National Diet Library’s public issue records agree on all four publication months. The 2015 and 2016 yearbooks date to March 2017 and March 2018, respectively, after the pilot’s 2016 training cutoff. Use their verified tables as retrospective controls. The catalogue supplies exact issue identifiers for an archive request and records library-only access to the preserved digital editions. Ask the prefecture separately for the historical weekly attachment’s release date and contents. [Yearbook release dates and catalogue records](../../Reports/2026-12-08_will_okinawa_yearbook_release_dates.md)

The [legacy workbook recovery](../../Reports/2026-12-08_will_okinawa_legacy_workbook.md) verifies `syuuho2809.zip` from the predecessor surveillance site. Its `RS` sheet gives all 14 age bins for the first nine native weeks of 2016. The bins sum to the printed weekly totals and all nine totals match both final controls. The workbook contains 155 reports under age two among 176 reported cases over these weeks. Later rows are placeholders in this edition. The workbook and the legacy index provide additional references for the prefectural request. [Archived weekly index](https://web.archive.org/web/20160314110427id_/http://idsc-okinawa.jp/syuhogepo.html)

The [same-vintage exposure replay](../../Reports/2026-12-09_will_okinawa_weekly_exposure_and_archive_migration.md) pairs the nine weeks with 34 sites apiece and matches all 54 local health-centre RSV count and rate pairs to the final yearbook. On those weeks the under-two share is 88.07% for the archived Okinawa counts and 71.59% for the reconciled Hokkaido counts. The old host’s migration notice dates its last listed weekly release to 23 March 2016 for W11. The [capture ledger](../../data/okinawa-2016-weekly-archive-migration.csv) identifies seven later workbook URLs, including W31, W36, W42 and W44. Will can request those files and the final age cross-tab to assess the seasonal comparison.

Will can request the **Okinawa prefecture-wide paediatric-sentinel RSV annual week-by-age export** or the four year-end `ＲＳ` workbook tabs for diagnosis years 2013–2016. Request one row for each local Monday–Sunday week and integer counts for all ages and the 14 bins (0–5 months, 6–11 months, ages 1 through 9 separately, 10–14, 15–19 and 20 or older). Ask for the week labels and interval bounds, including 2013 W01, 2015 W53 and 2016 W52, the generating release date and revision status, and definitions of zeros, missing or suppressed cells, and unknown age. If only a coarse aggregate can be released, request the all-age, under-two, and age-two-or-older counts with the same keys. Reconcile each weekly row to the matching prefectural and national all-age count and reconcile each age column to the source-year totals. The two crossing weeks stay in the reconciliation. Record differences by release before using the counts in a retained-location age sensitivity. [Prefectural contact directory](https://www.pref.okinawa.lg.jp/iryokenko/shippeikansensho/1005861/1006484.html)

## Replay

Use the four original yearbook ZIPs named in the [source receipts](../../data/okinawa-rsv-training-age-sources.csv) and the national Table 8-1, 12-1 and 14-1 workbooks for 2013–2016. The four yearbook archives were previously staged on 6 December 2026. The replay checks both sets of source bytes before reading the relevant year, uses Python with `openpyxl` and `xlrd`, and extracts each yearbook’s Table 3 with Poppler `pdftotext`. [National workbook retrieval](surveillance-audit-2013-2019.md#reproduce-the-tabulations) · [National file pins](../../scripts/surveillance_sources.sha256)

```sh
python3 -B scripts/check_okinawa_training_age_support.py \
  data/raw/okinawa-training-age data/raw/surveillance-audit
```

Run the weekly control check with the same final sources. Add the two ZIPs listed under the weekly filenames for 2013 and 2016. Their download links and SHA-256 pins are in the prefectural source receipts. The 2014 and 2015 weekly tables are in the same ZIPs as their annual age margins. The command writes diagnosis dates, strict split and the three counts for each native week. The six health-centre columns sum to the prefectural total, which equals the final national count on every row. [Prefectural source receipts](../../data/japan-regional-sentinel-sources.csv) · [Page references and validation](../../Reports/2026-12-07_will_okinawa_training_week_controls.md)

```sh
python3 -B scripts/check_okinawa_training_age_support.py \
  data/raw/okinawa-training-age data/raw/surveillance-audit --weekly-controls
```

For the conditional calculation, add the recovered 2016 W09 ZIP and the 2016 weekly control ZIP `ok-2016-03.zip`. The command checks the original workbook and both final all-age controls before using the nine confirmed rows. [Recovered archive and pins](../../Reports/2026-12-08_will_okinawa_legacy_workbook.md)

```sh
python3 -B scripts/check_okinawa_training_age_support.py \
  data/raw/okinawa-training-age data/raw/surveillance-audit \
  --legacy-2016-weekly-zip data/raw/okinawa-training-age/syuuho2809.zip
```

Replay inputs are limited to the four training source years. The 2021 workbook serves only as evidence of the export’s format. Neither tuning nor temporal evaluation outcomes enter the bounds.
