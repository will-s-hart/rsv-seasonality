# Match Canadian API contributors to original weekly PHAC reports

6 December 2026 · Starting main `1a5f79003ba51d7d8abb10785e66bd52c5fd2eb5` · [Canadian comparator qualification](https://github.com/will-s-hart/rsv-seasonality/issues/107)

All 5,350 lab-level test and detection pairs in the pinned Delphi snapshot have the same issue timestamp for both signals and match both integer counts on the same Saturday in original PHAC Table 1. The crosswalk records 42 original spellings for 26 API labels. It keeps Toronto Medical Laboratory and UHN / Mount Sinai Hospital as distinct published labels. The PHAC and API date match leaves the original provider's release timing and stable facility membership open. The three incompatible zero-test and positive-detection pairs agree in both sources and fail the eligibility rule. [Crosswalk](../data/canada-rvdss-lab-labels.csv) · [Snapshot and issue-time audit](https://github.com/will-s-hart/rsv-seasonality/pull/105)

The original PHAC tables contain 78 mapped contributor rows absent from the API snapshot. Forty-six have positive tests and compatible detections. They occur on the two dates with no API lab rows, 11 August 2018 and 23 November 2019. On 9 November 2019, the original Table 1 contains 11 Ontario rows with both RSV values marked unavailable. Their absence from the API provides no basis for filling a count. Preserve the PHAC and API releases as separately pinned inputs. [PHAC source receipts](../data/pilots/canada-rvdss/)

## Stable label coverage

Select labels that have a positive test denominator and a compatible detection count on every available API training Saturday from 5 September 2015 through 31 December 2016. This selects 13 labels before examining tuning or evaluation support. The table reports Saturdays with eligible pairs for every selected label in each province. All common eligible pairs agree on their values. The PHAC columns use the original reports throughout. The common columns require both sources.

| Province | Selected labels | Training PHAC / common (70) | Tuning PHAC / common (52) | Evaluation PHAC / common (104) |
| --- | ---: | ---: | ---: | ---: |
| Ontario | 8 | 70 / 70 | 49 / 49 | 98 / 96 |
| Quebec | 4 | 70 / 70 | 52 / 52 | 103 / 101 |
| Saskatchewan | 1 | 70 / 70 | 52 / 52 | 99 / 97 |
| All three provinces on the same dates | 13 | 70 / 70 | 49 / 49 | 92 / 90 |

The candidate fixed-label streams represent selected contributors within those provinces. Saskatchewan's result represents one reporting label, and the crosswalk supplies no fixed lab cohort for Atlantic or British Columbia. PHAC labels can group laboratories or reflect reporting organization changes. Denominators measure reported RSV tests under the source programme. The comparison supplies no verification of patient catchment, stable diagnostic eligibility, or assay uniformity. The two absent original reports in 2013–2014 still matter for a separate full-span comparison. [Federal archive coverage](https://github.com/will-s-hart/rsv-seasonality/pull/104)

## Replay

Stage the [earlier PHAC reports](../data/pilots/canada-rvdss-early/) and [later PHAC reports](../data/pilots/canada-rvdss/) under their recorded filenames. Stage the two lab CSVs referenced in the [pinned Delphi receipt](https://github.com/will-s-hart/rsv-seasonality/blob/2638640b1ee8a07ea2725599ccad6f7f2f74ce01/data/canada-rvdss-lab-sources.csv), then pass that receipt as the fourth argument. The command verifies each of the 104 earlier archived Table 1 digests and native dates, all 122 later full source digests and both Delphi CSV digests. It writes the cohort coverage by province and Saturday by default. Add `--by pair` to see per-label matches and provider-specific gaps locally.

The replay uses the existing PHAC readers and requires `lxml`, `pdfplumber` and Poppler's `pdftotext`.

```sh
python -B scripts/check_canada_rvdss_lab_crosswalk.py \
    "$PHAC_EARLY" "$PHAC_LATE" "$DELPHI_SNAPSHOT" "$DELPHI_RECEIPT"
```

A separate HTML parser, direct PDF table extraction and SQL join reproduced all 5,428 contributor rows and 678 province-week summaries. The earlier HTML wrappers differed from the original capture on all 104 pages, and the Table 1 hashes matched all pins. Changing an API issue timestamp and recomputing its file digest caused the comparison to fail before emitting data. The pair CSV SHA-256 is `c8255af6cdd06d9c442fbca68926249b2e27dc86252ebcf27cc71ed0129fc261`. The coverage CSV SHA-256 is `eea96c442335da03dc5b327a451559be94a50e4cf8174f4f827095622cd49e2f`. All 152 existing Python fixtures and Julia setup on 1.10.14 and 1.11.2 passed.

Will can use the original PHAC rows throughout a proposed fixed-label comparison and record complete support in each period. The choice of stream and missingness rule requires review. Once reporting support and comparability are established, Torkel can check winter climate support for the candidate geography under [#107](https://github.com/will-s-hart/rsv-seasonality/issues/107).
