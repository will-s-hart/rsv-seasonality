# Quebec’s provincial RSV assay timing across four winters

12 December 2026 · [Starting main `6937378049b716bc8e9dff1c27cf53fcdef23297`](https://github.com/will-s-hart/rsv-seasonality/commit/6937378049b716bc8e9dff1c27cf53fcdef23297) · [Canadian qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

Quebec’s original provincial RT-PCR and all-assay positivity reached their weekly and three-week maxima on the same dates in each of four winters. In 2015–16 both weekly peaks fall on 6 February and both pooled peaks centre on 30 January. Requiring the original federal issue to match both provincial all-assay counts moves all four maxima to 23 January. In 2016–17 that requirement excludes 24 December and leaves both weekly peaks on 21 January and both pooled peaks on 28 January. [Earlier 2013–14 comparison](2026-12-09_will_quebec_2013_14_assay_footprint.md) · [Earlier 2014–15 comparison](2026-12-09_will_quebec_2014_15_assay_receipt.md)

## Positivity on dates with an original PHAC pair

The 29-Saturday windows begin on 12 October 2013, 11 October 2014, 10 October 2015 and 8 October 2016. The main comparison keeps dates with positive published denominators for provincial RT-PCR, provincial all assays and the original PHAC Quebec all-assay pair. Both curves use counts from the same issue of the Institut national de santé publique du Québec (INSPQ). PHAC is a date and publication-consistency control. A three-week pool sums detections and tests across three consecutive eligible native Saturdays, and the table gives its centre. The 2016–17 winter spans the train–tune cutoff and is a descriptive comparison. [Original federal counts and gaps](../notes/audits/canada-rvdss-early-regions.md) · [2016–17 cutoff audit](2026-12-10_will_quebec_2016_17_group_assays.md)

| Winter | Shared weeks / pooled centres | Weekly peak end | Weekly RT-PCR / all assays | Pooled peak centre | Pooled RT-PCR / all assays |
| --- | ---: | --- | --- | --- | --- |
| 2013–14 | 27 / 23 | 1 March | 87/577 (15.08%) / 222/1,257 (17.66%) | 1 March | 263/2,093 (12.57%) / 697/4,275 (16.30%) |
| 2014–15 | 27 / 21 | 7 February | 222/1,400 (15.86%) / 353/1,907 (18.51%) | 31 January | 602/4,083 (14.74%) / 973/5,599 (17.38%) |
| 2015–16 | 29 / 27 | 6 February | 155/973 (15.93%) / 276/1,466 (18.83%) | 30 January | 435/3,002 (14.49%) / 801/4,435 (18.06%) |
| 2016–17 | 29 / 27 | 21 January | 423/2,318 (18.25%) / 512/2,696 (18.99%) | 28 January | 1,289/7,364 (17.50%) / 1,596/8,607 (18.54%) |

The common support excludes 21 and 28 December 2013 because the federal issue is missing and the next federal issue prints a zero pair. It excludes 27 December 2014 because the federal issue is missing and 14 February 2015 because the provincial PDF is unavailable. Using every available INSPQ issue instead adds the three provincial-only dates and preserves every maximum date and peak fraction. RT-PCR accounts for 52.26%, 73.59%, 74.34% and 85.05% of provincial tests on the four shared winter calendars. The two streams have different denominators, with the RT-PCR counts included in the all-assay totals. [2013–14 issue recovery](2026-12-09_will_quebec_early_winter_source_support.md) · [2014–15 archive gap](2026-12-09_will_quebec_2014_15_assay_receipt.md)

## Requiring exact agreement with the original federal pair

The exact agreement sensitivity retains 27, 25, 25 and 28 native weeks, yielding 23, 18, 17 and 24 complete pools, respectively. Dates and peak fractions are unchanged in three winters. In 2015–16 the four excluded dates are 10 October, 26 December, 6 February and 19 March. Excluding 6 February alone removes both weekly maxima and the 30 January pool, which contains that week. It gives the same 23 January replacements as removing all four dates. The weekly maxima become 149/1,013 for RT-PCR and 257/1,444 for all assays. The pooled maxima become 416/3,074 and 759/4,382. The 6 February federal issue includes 10 more detections and 24 more tests at Ouest du Québec than the INSPQ pair. [2015–16 vintage differences](2026-12-06_will_canada_rvdss_quebec_assays.md)

The original 24 December 2016 INSPQ province pair is 227/1,750 and its three provincial assay columns sum to that pair. PHAC originally reports 174/1,275. Use the week only in the comparisons that allow the original province pairs to differ. The separate page 2 Saguenay–Lac-Saint-Jean row prints three detections and one test, so the Nord-Est fine-region assay bounds for that week remain unavailable. The provincial timing calculation uses the reconciled page 1 pairs. [Provincial issue and federal reconciliation](2026-12-10_will_quebec_2016_17_group_assays.md) · [Fine-region receipt](2026-12-11_will_quebec_2016_17_regional_rtpcr.md)

## Qualification

The provincial PCR series can serve as a separately labelled timing sensitivity on these windows. The 2015–16 result shows why its eligibility rule needs to accompany the peak dates. Provinces and fixed reporting groups retain their original all-assay comparison. INSPQ assigns the RSV counts to the location of the reporting sentinel laboratory. Will can ask the Laboratoire de santé publique du Québec and PHAC for the dated Ouest du Québec inputs behind 6 February, the corrected Saguenay row, and the weekly assay, facility, care-setting and residence or referral margins. Torkel can assess the weather footprint once those reporting geographies are established. [Laboratory geography and assay coverage](../notes/audits/canada-rvdss-quebec-lab-location.md) · [Qualification #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

## Replay

Stage the 115 available INSPQ PDFs under the filenames in the four source ledgers. Keep the 14 February 2015 entry marked unavailable. The replay verifies the source PDF digests and already audited assay transcriptions or reads the text pages with Poppler. It checks the provincial assay total and the original federal count-file digests, keeps positive denominators, and ranks exact ratios with all tied maxima retained. The two count exports contain the archived original Table 1 pairs. [2013–14 sources](../data/canada-rvdss-quebec-2013-14-sources.csv) · [2014–15 sources](../data/canada-rvdss-quebec-2014-15-assay-receipt.csv) · [2015–16 sources](../data/canada-rvdss-quebec-assay-sources.csv) · [2016–17 sources](../data/canada-rvdss-quebec-2016-17-assay-sources.csv) · [Early PHAC counts](../data/pilots/canada-rvdss-early/counts.csv) · [Federal library archive counts](../data/pilots/canada-rvdss-library-archive/counts.csv)

```sh
python3 -B scripts/compare_canada_rvdss_quebec_assay_timing.py "$INSPQ_PDFS" \
  > results/canada-quebec-assay-winter-timing.csv
```

Two replays matched at SHA-256 `79b47f26ac5c791c5f238bab34ad52e6a979db8383f19fd91f26d717440b4528`. All 115 fresh PDF downloads matched the existing pins. An independent MuPDF read of all 36 later-winter text tables, combined with the previously audited transcriptions for the remaining issues, and a separate SQLite calculation matched all 48 output rows. The SQLite check joins consecutive native dates and compares ratios by integer cross-products. Substituting the next INSPQ issue for 8 October 2016 failed the PDF digest check before output. Julia 1.11.2 setup and all 295 Python fixtures passed, including a fixture for missing dates, differing federal pairs and tied maxima.
