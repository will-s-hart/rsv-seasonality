# The 7 March correction to Canada’s 27 December 2014 RSV figure

14 December 2026 · [Starting main `49803ce1b80c06944b93a97248f5c1a8c5707631`](https://github.com/will-s-hart/rsv-seasonality/commit/49803ce1b80c06944b93a97248f5c1a8c5707631) · [Canadian comparator #107](https://github.com/will-s-hart/rsv-seasonality/issues/107)

The 7 March 2015 PHAC Figure 2 changes the Prairies pair for 27 December 2014 from **148 detections in 1,745 tests to 45 in 685**. That accounts for the entire change in the national pair from 750 in 7,127 to 647 in 6,067. Both language editions agree, and the 29 August figure retains the corrected holiday pair. Ontario and Quebec retain 270 in 2,357 and 271 in 2,400, the pairs used in the earlier provincial timing sensitivity. The national seasonal catalogue gives 547 in 5,731 for the same report week. The original federal weekly Table 1 remains unavailable. [28 February Figure 2](https://web.archive.org/web/20160709095708id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/08/assets/longdesc/ld-te_f2-eng.php) · [7 March Figure 2](https://web.archive.org/web/20160709095653id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/09/assets/longdesc/ld-te_f2-eng.php) · [29 August Figure 2](https://web.archive.org/web/20160709094828id_/http://www.phac-aspc.gc.ca/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/34/assets/longdesc/ld-te_f2-eng.php) · [Provincial timing sensitivity](2026-12-12_will_canada_rvdss_2014_15_winter_vintages.md) · [National seasonal catalogue extraction](../data/pilots/canada-rvdss-national/counts.csv)

## Figure changes and cumulative controls

The 28 February cumulative table falls 103 detections and 1,060 tests below the sum of the Prairies figure and exceeds the sum of the Ontario figure by 207 detections and 1,074 tests. On 7 March, the figures for all five regions and Canada sum to their same-issue cumulative tables. The dated changes to the six earlier report weeks reconcile the prior gaps and the increase in the cumulative table beyond the 7 March weekly pair. [28 February Tables 1–2](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/08/assets/pdf/rvdi2015-08.pdf) · [7 March Tables 1–2](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/09/assets/pdf/rvdi2015-09.pdf)

| Area | Earlier report week | Change in detections | Change in tests |
| --- | --- | ---: | ---: |
| Prairies | 27 Dec 2014 | −103 | −1,060 |
| Prairies | 21 Feb 2015 | 0 | +1 |
| Prairies | 28 Feb 2015 | +24 | +3 |
| Ontario | 10 Jan 2015 | +117 | +444 |
| Ontario | 17 Jan 2015 | +45 | +318 |
| Ontario | 24 Jan 2015 | +45 | +312 |
| Ontario | 28 Feb 2015 | +35 | +200 |

The Prairies holiday reduction exactly equals its earlier figure surplus. The two other Prairies adjustments sum to 24 detections and four tests, matching the increase beyond the current weekly pair in the cumulative Table 2 under the printed Alberta label. For Ontario the three January changes match its earlier figure shortfall, and the 28 February adjustment matches its 35-detection and 200-test increase beyond the weekly pair. The cumulative controls tie the changes to published report weeks and aggregate reporting labels. Facility assignments and specimen dates still require the underlying submissions. [Earlier January editions](2026-12-12_will_canada_rvdss_2014_holiday_figure_vintages.md)

The 29 August figure ends on 22 August. Adding the 29 August Table 1 pair leaves the reconstructed national season one detection and 306 tests below cumulative Table 2. Ontario supplies the one detection and 229 of those tests. The remaining 77 tests are in the Prairies. Internet Archive availability returned no captures for the expected English and French original issue and Table 1 routes for the two federal archive gaps. Keep the original 27 December absence in the common-week comparison and retain the figures at their own vintages. Will can ask PHAC for the holiday Table 1, the Alberta aggregate behind the February adjustments, and the dated Ontario corrections and seasonal catalogue reconciliation. Torkel’s weather assessment still depends on an eligible observation footprint. [29 August Tables 1–2](https://www.canada.ca/content/dam/phac-aspc/migration/phac-aspc/bid-bmi/dsd-dsm/rvdi-divr/2014-2015/34/assets/pdf/rvdi2015-34.pdf) · [Original federal archive gaps](2026-12-06_will_canada_rvdss_library_archive.md)

## Reproduction

Download the six archive captures with the filenames and hashes in the [Figure 2 source ledger](../data/canada-rvdss-2014-15-holiday-revision-sources.csv). Save the three PHAC PDFs under the published receipt filenames `2015-02-28.pdf`, `2015-03-07.pdf` and `2015-08-29.pdf` in the same scratch directory. The parser derives integer detection counts consistent with the printed positivity precision, using the sum of regional counts for the national control. Use native printed Saturdays. PHAC reports are reusable under the federal open licence. [Original PDF pins](../data/pilots/canada-rvdss-early/sources.csv) · [Open Government Licence – Canada](https://open.canada.ca/en/open-government-licence-canada)

```sh
python3 -B scripts/audit_canada_rvdss_2014_15_holiday_revision.py "$SOURCES" > "$SCRATCH/holiday-revision.csv"
```

Two local replays matched at SHA-256 `4705ff47d2ab3ab02971b48d5680ba7855a3af14fd1f3d0ca269ba32486dcfc8`. A separate standard-library HTML parse, integer enumeration and Poppler PDF read matched 642 bilingual figure pairs, 42 PDF pairs and all 56 receipt rows. Modified Figure 2 and PDF inputs were rejected before output. Julia 1.11.2 setup and all 344 Python fixtures passed.
