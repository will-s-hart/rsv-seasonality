# Canada’s 2014–15 RSV season-end and catalogue counts

14 December 2026 · [Starting main `48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e`](https://github.com/will-s-hart/rsv-seasonality/commit/48da6bf0a7f4bd5be2e5deefc22c2ba8911f9b0e) · [Canadian comparator #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The January 2018 national catalogue agrees with the latest verified 2014–15 weekly reconstruction on **36 of 53 report weeks**. Eleven weeks from November through April have fewer detections and tests in the catalogue. Six from July through August have more tests. The holiday difference on 27 December 2014 is part of this wider revision pattern. The original 27 December Table 1 remains unavailable. Both dates missing from the original 2013–2019 federal archive still returned HTTP 404 at the official PDF URLs. [2014 holiday figure audit](2026-12-12_will_canada_rvdss_2014_holiday_figure_vintages.md) · [Original archive gaps](2026-12-06_will_canada_rvdss_library_archive.md)

## Season and weekly controls

The last weekly issue dates cumulative Table 2 from Sunday 24 August 2014 through Saturday 29 August 2015. Its Figure 2 stops on 22 August. Add the 29 August Table 1 national pair of 1 detection in 1,298 tests to compare the 53-week totals. Both catalogue copies cover the same 53 Saturdays, including W53 ending 3 January 2015, and cite January 2018 access to the Influenza and Respiratory Infectious Diseases Database System. All 52 Figure 2 national pairs agree with the sum of the five regions at the printed precision. [English Figure 2](https://web.archive.org/web/20160709094828id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/34/assets/longdesc/ld-te_f2-eng.php) · [29 August Tables 1–2](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/34/assets/pdf/rvdi2015-34.pdf) · [National catalogue provenance](../data/pilots/canada-rvdss-national/README.md)

| National publication | Detections | Tests |
| --- | ---: | ---: |
| 29 August 2015 Figure 2 plus current Table 1 | 16,614 | 200,806 |
| 29 August 2015 cumulative Table 2 | 16,615 | 201,112 |
| January 2018 catalogue extract | 15,880 | 197,355 |
| Catalogue minus Figure 2 plus Table 1 | −734 | −3,451 |
| Catalogue minus cumulative Table 2 | −735 | −3,757 |

| Report week ending | Season-end weekly pair, detections / tests | Catalogue pair, detections / tests | Catalogue difference |
| --- | ---: | ---: | ---: |
| 27 December 2014 | 647 / 6,067 | 547 / 5,731 | −100 / −336 |
| 3 January 2015, W53 | 965 / 8,901 | 848 / 8,457 | −117 / −444 |
| 31 January 2015 | 1,323 / 8,708 | 1,082 / 7,741 | −241 / −967 |
| 18 July 2015 | 1 / 1,327 | 2 / 1,405 | +1 / +78 |
| 29 August 2015 | 1 / 1,298 | 1 / 1,346 | 0 / +48 |

The 31 January reduction is the largest for both fields. The eleven reductions remove 735 detections and 3,836 tests. The six summer increases add one detection and 385 tests. On the 52 dates with an original weekly Table 1, its tally is 13,975 detections in 182,757 tests. The season-end reconstruction and catalogue give 15,967/194,739 and 15,333/191,624 on those same dates. The 29 August pair is the sole exact match between the original and reconstructed pairs on these dates. The catalogue differs from the original weekly pair on all 52 dates. [Original weekly source receipts](../data/pilots/canada-rvdss-early/) · [Recovered 4 July original](../data/pilots/canada-rvdss-library-archive/)

The catalogue footer reports 32 sentinel laboratories, including 17 in Ontario. The cumulative August Table 2 shows 16 Ontario reporting labels with positive RSV test totals. Those rows sum exactly to the Ontario cumulative pair of 4,410 detections in 70,337 tests. A lab-to-label crosswalk and dated extracts are needed to attribute the catalogue differences to contributors. The national catalogue provides no area allocation. Will can ask PHAC for the original 27 December Table 1, the dated extracts for the 17 different national weekly pairs, and the dated scope, assay and contributor records behind the holiday and 31 January adjustments. The 20 December qualification uses original same-issue provincial support. [Comparator status](2026-12-13_will_canada_december_status.md) · [English catalogue CSV](https://health.canada.ca/apps/open-data/fluwatch/FluWatch2014-2015RespiratoryVirusDetectionsIsolations-en.csv) · [French catalogue CSV](https://health.canada.ca/apps/open-data/fluwatch/FluWatch2014-2015RespiratoryVirusDetectionsIsolations-fr.csv)

## Reproduce

Save the three files in the [season close source ledger](../data/canada-rvdss-2014-15-season-close-sources.csv) under their listed filenames. Save the catalogue’s 2014 English CSV using the filename in the [national source ledger](../data/pilots/canada-rvdss-national/sources.csv) and the closing PDF as `2015-08-29.pdf` from the [weekly source ledger](../data/pilots/canada-rvdss-early/sources.csv). The replay checks the five source hashes and three committed data hashes, compares both language editions and writes one row per Saturday. The original Table 1 columns are empty for the holiday gap. Use Python with `lxml` and `pdfplumber`.

```sh
python3 -B scripts/audit_canada_rvdss_2014_15_season_close.py "$SOURCES" \
    > "$SCRATCH/canada-rvdss-2014-15-season-close.csv"
```

Two replays produced the same 53-row CSV at SHA-256 `b95b40528655adb3e65bb970de27eb39cddc6ca91c137d3ec5a68ae9b3c8d758`. A separate standard-library HTML read and exact integer enumeration matched 312 pairs per language. An independent CSV read matched all 53 catalogue pairs in both languages. Poppler matched both closing PDF controls, the 16 Ontario labels and their cumulative sum. An independent SQLite join matched all 52 original Table 1 pairs. Altering each source file in turn failed its checksum before output. Julia 1.11.2 setup and all 344 Python fixtures passed.
