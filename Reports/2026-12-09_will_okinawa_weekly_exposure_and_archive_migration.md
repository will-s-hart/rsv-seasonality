# Okinawa weekly age exposures and the 2016 archive move

9 December 2026 · Starting main `cc793aa23854900812343f364c732eb87a81f95e` · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

The recovered Okinawa workbook pairs the 2016 W01–W09 age counts with **34 paediatric sentinel sites each week**. Three other disease tables from the same workbook give exact site counts for every health-centre area and week. The workbook and final Okinawa yearbook agree on all 54 area-level RSV count and rate pairs. The national counts printed in those same two sources differ in all nine weeks, by 114 reports in total. This verifies the local exposure for the archived age slice and documents a national revision on the same calendar. [Recovered workbook and source pins](2026-12-08_will_okinawa_legacy_workbook.md) · [Regional denominator method](../notes/audits/japan-regional-sentinel-denominators.md#reconstruction-and-comparison)

## Compare age composition on the same nine diagnosis weeks

The complete intervals run from 4 January through 6 March 2016. Okinawa had 155 reports under age two among 176, or 88.07%. Hokkaido had 494 among 690 on the same dates, or 71.59%. The pooled difference was 16.47 percentage points using the unrounded shares. Hokkaido’s published counts match NESID's local all-age rows and annual age margins. Okinawa’s weekly ages come from the archived edition and its final weekly all-age totals agree. Whether final Okinawa ages preserve those weekly assignments is open. [Verified Hokkaido age source](../notes/audits/hokkaido-weekly-notification-age-mix.md) · [Okinawa final controls](2026-12-07_will_okinawa_training_week_controls.md)

| Prefecture | Complete weeks | Reported site-weeks | All-age reports | Reports under two | Under-two share |
| --- | ---: | ---: | ---: | ---: | ---: |
| Okinawa | 9 | 306 | 176 | 155 | 88.07% |
| Hokkaido | 9 | 1,278 | 690 | 494 | 71.59% |

The populations served, test eligibility and age-specific ascertainment remain open for both networks. The comparison describes the notification mixtures on these nine intervals. A seasonal comparison and a pooled age adjustment still depend on the remaining Okinawa age assignments. [Conditional seasonal bounds](2026-12-08_will_okinawa_conditional_age_bounds.md)

## Locate the missing Okinawa releases

The archived predecessor home page dates the W11 update to **23 March 2016**, identifies that week as the last release on the old host and points readers to the prefectural site. The new host’s 7 April capture labels its diagnosis period as W13 and links the Excel ZIP and PDF. Six subsequent unique weekly indexes give corresponding links through W44. The archive records establish release references on both hosts and the diagnosis dates for the listed editions. The W12 route and the workbook bodies remain unresolved. [Legacy migration notice](https://web.archive.org/web/20160413034920id_/http://www.idsc-okinawa.jp/) · [7 April prefectural capture](https://web.archive.org/web/20160407232410id_/http://www.pref.okinawa.jp/site/hoken/eiken/kikaku/kansenjouhou/home.html) · [Dated capture ledger](../data/okinawa-2016-weekly-archive-migration.csv)

| Diagnosis week | Monday–Sunday interval | Workbook reference | Earliest verified index capture, UTC |
| --- | --- | --- | --- |
| 2016 W11 | 14–20 March | Legacy weekly index referenced in update notice | 13 April 2016 |
| 2016 W13 | 28 March–3 April | `syuuho2813.zip` | 7 April 2016 |
| 2016 W21 | 23–29 May | `syuuho2821.zip` | 7 June 2016 |
| 2016 W26 | 27 June–3 July | `syuuho2826.zip` | 11 July 2016 |
| 2016 W31 | 1–7 August | `syuuho2831.zip` | 13 August 2016 |
| 2016 W36 | 5–11 September | `syuuho2836.zip` | 16 September 2016 |
| 2016 W42 | 17–23 October | `syuuho2842.zip` | 26 October 2016 |
| 2016 W44 | 31 October–6 November | `syuuho2844.zip` | 11 November 2016 |

The legacy RSV graph page links images 3 and 4. Their original replay routes returned HTTP 404, and the exact archive index queries had no captures. Six surviving week 11 image files cover influenza, infectious gastroenteritis and mumps. The seven post-move workbook URLs returned HTTP 404 at the current provider routes. The exact Internet Archive index queries returned no entries for those ZIPs. The linked dates and filenames provide a concrete request for the prefectural records, with W31, W36, W42 and W44 useful for seasonal coverage. Will can request those alongside the previously identified year-end editions and the final or revised 2013–2016 ages, with publication dates and definitions of missing and suppressed rows. [Legacy RSV graph page](https://web.archive.org/web/20160410011923id_/http://idsc-okinawa.jp/houkokusu/kansen2016HTML/59.html) · [Legacy W11 influenza graph](https://web.archive.org/web/20160507222611id_/http://idsc-okinawa.jp/houkokusu/kansen2016HTML/syuuho-jpg/syuuho_page0001.jpg) · [Year-end references](2026-12-07_will_okinawa_weekly_archive_provenance.md)

## Replay

The exposure checker verifies the ZIP and member digest of the W09 workbook, the 2016 Okinawa yearbook ZIP, the Hokkaido age CSV and the three final 2016 NESID workbooks. It reads the W09 workbook’s `平成28年各保健所毎集計` and `RS` sheets and the 2016 yearbook’s pages 4–5. The archived site estimates intersect integer denominator intervals from group A streptococcal pharyngitis, infectious gastroenteritis and hand, foot and mouth disease. It checks the archived RSV rates against those intervals and uses national Table 14-1 for the final prefectural exposures. The replay uses only 2016 source records. [Prefectural files and pins](../data/japan-regional-sentinel-sources.csv) · [Hokkaido pin](../data/hokkaido-rsv-weekly-age-sources.csv) · [Final workbook retrieval and checks](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python3 -B scripts/check_okinawa_legacy_exposure.py \
  "$OKINAWA_W09_ZIP" "$OKINAWA_2016_YEARBOOK_ZIP" "$HOKKAIDO_2016_AGE_CSV" "$FINAL_WORKBOOKS" \
  > results/okinawa-2016-legacy-exposure.csv
```

The capture ledger records the decoded HTML SHA-256 and the original Internet Archive payload digest for each entry. The same diagnosis periods and ZIP references appear in the second W13, W31 and W36 captures. The earlier and later W31 and W36 bodies are identical. The April legacy capture explicitly gives the 23 March update date. Treat that stated date separately from the April capture timestamp.

Two runs reproduced the nine-row CSV at SHA-256 `f7a9f1476f8ad8ceb54f7c6a2316265a8c5027621543bd5d41798fc8c521890e`. Independent enumeration of the workbook XML’s count and rate cells recovered the same six site counts in every week, 3, 12, 7, 8, 2 and 2 in the printed area order. A modified ZIP failed the SHA-256 check before producing output. Independent HTML extraction reproduced the eight ledger rows. The 223 Python fixtures, Julia 1.11.2 setup and Git whitespace check passed.
