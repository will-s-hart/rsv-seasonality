# Hokkaido’s archived weekly reporting vintages

10 December 2026 · Starting main `5743bf316bf059cd4c6d15468e8bd1ce9595aad1`

Five Hokkaido weekly CSVs captured in 2015–2016 pair RSV counts with printed rates and support a single paediatric site denominator each. A separate replay of the prefectural HTML pages finds **13 weeks with a visible RSV rate change** in 2018–2019, including the two already documented. Together the sources give dated examples of case-count revisions, site-denominator revisions, and changes that a two-decimal display cannot identify. [Capture and payload ledger](../data/hokkaido-weekly-vintage-captures.csv) · [Earlier W16 and W32 replay](2026-12-09_will_hokkaido_sentinel_revision_dates.md)

## Five early paired releases

Each archived CSV prints counts and rates for Hokkaido and 30 constituent health-centre areas. Their counts sum to the prefectural total for all ten paediatric streams checked. The nine non-RSV pairs imply the site denominators below, and the RSV pair is compatible with each denominator. All five RSV counts agree with the pinned national weekly CSVs, which leave the RSV rate blank. The final national site counts agree on all five weeks, while the RSV count is higher on three. [National weekly files and date pins](../data/japan-idwr-preliminary-2013-2019.csv) · [Final workbook pins](../scripts/surveillance_sources.sha256)

| Diagnosis week | Hokkaido CSV capture UTC | Contemporaneous RSV count / sites / rate | Final RSV count / sites |
| --- | --- | --- | --- |
| 2015 W01 | [15 January 2015](https://web.archive.org/web/20150115053738id_/http://www.iph.pref.hokkaido.jp:80/kansen/weekunitdata.csv) | 199 / 143 / 1.39 | 207 / 143 |
| 2015 W09 | [10 March 2015](https://web.archive.org/web/20150310213524id_/http://www.iph.pref.hokkaido.jp:80/kansen/weekunitdata.csv) | 76 / 143 / 0.53 | 76 / 143 |
| 2015 W20 | [23 May 2015](https://web.archive.org/web/20150523024205id_/http://www.iph.pref.hokkaido.jp:80/kansen/weekunitdata.csv) | 29 / 143 / 0.20 | 29 / 143 |
| 2015 W42 | [26 October 2015](https://web.archive.org/web/20151026060705id_/http://www.iph.pref.hokkaido.jp:80/kansen/weekunitdata.csv) | 244 / 142 / 1.72 | 246 / 142 |
| 2016 W29 | [31 July 2016](https://web.archive.org/web/20160731223159id_/http://www.iph.pref.hokkaido.jp:80/kansen/weekunitdata.csv) | 74 / 142 / 0.52 | 76 / 142 |

The prefectural HTML captured on 30 July 2016 shows the same ten W29 rates as the CSV captured the next day. The national W29 weekly page has a recorded 2 August posting date. Hokkaido had published its own RSV rate before national IDWR added that field in 2018. The 2015 W09 sources also differed in gastroenteritis, with 490 cases in the Hokkaido CSV and 488 in the national weekly CSV on the same inferred 143 sites. The national date and both values belong to their respective releases. [Hokkaido W29 page](https://web.archive.org/web/20160730074205id_/http://www.iph.pref.hokkaido.jp:80/kansen/weekunitinfection.html) · [National W29 posting](https://id-info.jihs.go.jp/niid/ja/data/6648-idwr-sokuho-data-j-1629.html) · [IDWR reporting history](../notes/audits/japan-sentinel-reporting-history-2013-2019.md#notification-rules-and-published-rates)

## Changes in the rolling HTML tables

The 65 exact HTML captures contain 310 prefecture-week rate vectors for 103 distinct diagnosis weeks. Sixteen early pages show the latest week only. Forty-nine pages show six labelled weeks, including the latest. Of the 63 weeks visible in multiple captures, 29 change in at least one paediatric rate and 13 change in RSV. The capture set has irregular gaps and includes only the weeks each page displays. These fractions describe the recovered pages. [Exact capture list and hashes](../data/hokkaido-weekly-vintage-captures.csv)

Among the 13 RSV changes, 11 earliest captured vectors match the same-week national preliminary vector across all ten rates. All 13 last captured vectors match both the retained regional rates and the final national rates at display precision. Nine of those 11 corroborated transitions have unchanged site counts and higher RSV counts. The two previously documented transitions, 2018 W16 and W32, each add two sites. Across all 29 changed weeks, 25 earliest vectors match the national preliminary rates, and 28 last vectors match the retained region and final national rates. The remaining late mismatch is hand, foot and mouth disease in 2018 W43. [Regional source pins](../data/hokkaido-sentinel-revision-sources.csv) · [W43 last visible page](https://web.archive.org/web/20181116121729id_/http://www.iph.pref.hokkaido.jp/kansen/weekunitinfection.html)

| Selected diagnosis week | Captured change in RSV rate | Same-week count and site evidence |
| --- | --- | --- |
| 2018 W12 | 0.85 to 0.86 between 4 and 13 April | 118 to 120 on 139 sites |
| 2018 W17 | 1.07 to 1.09 between 9 and 17 May | 151 to 154 on 141 sites |
| 2018 W28 | 0.55 to 0.59 between 25 July and 1 August | 77 to 82 on 140 sites |
| 2018 W40 | 0.81 to 0.78 between 17 and 24 October | The national weekly release gives 108 / 140 and 0.77. The final pair is 109 / 140. |
| 2018 W41 | 0.76 to 0.74 between 24 and 31 October | The national weekly and final sources give 104 / 140 and 0.74. |
| 2018 W51 | 2.04 to 2.14 between 2 and 16 January 2019 | 286 to 300 on 140 sites |
| 2019 W43 | 1.43 to 1.45 between 5 and 20 November | 196 to 199 on 137 sites |

The first Hokkaido views of 2018 W40 and W41 give neither counts nor denominators. The national preliminary pairs therefore cannot establish the early regional count or site count on those weeks. In 2018 W10, the national preliminary and final count rises from 122 to 123 on 139 sites, while both display 0.88. Preserve the original count, denominator and edition whenever the paired source is available. [W40 early Hokkaido page](https://web.archive.org/web/20181017132537id_/http://www.iph.pref.hokkaido.jp/kansen/weekunitinfection.html) · [W41 early page](https://web.archive.org/web/20181024135034id_/http://www.iph.pref.hokkaido.jp/kansen/weekunitinfection.html) · [Weekly national source ledger](../data/japan-idwr-preliminary-2013-2019.csv)

The W51 change has the largest displayed RSV difference among the recovered transitions. The 2 January capture shows 2.04 before the national weekly page’s recorded 8 January posting date. The 16 January capture already shows 2.14. The archive lists a 9 January digest but the exact replay redirects to the 2 January capture and returns that payload. The ledger records the missing intermediate body and the observed revision window stays 2–16 January UTC. [2 January capture](https://web.archive.org/web/20190102094630id_/http://www.iph.pref.hokkaido.jp/kansen/weekunitinfection.html) · [16 January capture](https://web.archive.org/web/20190116132439id_/http://www.iph.pref.hokkaido.jp/kansen/weekunitinfection.html) · [Archive index](https://web.archive.org/cdx/search/cdx?url=www.iph.pref.hokkaido.jp%2Fkansen%2Fweekunitinfection.html&from=2013&to=2019&output=json&filter=statuscode%3A200&collapse=digest)

The 12 December follow-up recovered the exact 9 January payload. It shows the revised W51 rate by 9 January and has its own replay digest. The counts and dates above describe the earlier capture set. [Follow-up evidence](2026-12-12_will_hokkaido_2018_yearend_revision.md)

## Verification and follow-up

The checker verifies all 70 exact payloads against both SHA-256 and Internet Archive CDX digests. It verifies the reporting dates and labelled ISO-week columns across year changes. The comparisons verify 34 national weekly CSVs, 20 regional series and the ten required annual workbooks. Blank paired counts and rates contribute zero to the area count sums and compare as 0.00 for the rolling displays when source pairs are both dashes. Site bounds use only count and rate pairs from the nine non-RSV control streams. The JSON emits the observed change intervals and national and prefectural comparisons, with exact source values kept separate from matching rounded displays. [Checker](../scripts/check_hokkaido_weekly_vintages.py) · [Case and rate reconstruction](../notes/audits/japan-regional-sentinel-denominators.md#reconstruction-and-comparison)

Download the exact rows in the capture ledger under the listed names. Save the 34 matching national pre-final weekly CSVs under their year-week names. Use the 2018–2019 `hh-*` source filenames from the two regional ledgers and stage the corresponding final workbook files. The replay uses Python with lxml and openpyxl. Two runs produced byte-identical JSON at SHA-256 `e16ccc65c128d2ab57e111934912d82ba70bba1e40b42d26abfd033898b60e2a`. A separate HTML and CSV read reproduced all 30 change intervals and 50 legacy count sums. Integer enumeration with exact fractions reproduced all five site denominators. A mutated capture failed its digest check before emitting output. The 223 Python fixtures and Julia 1.11.2 setup check passed. [Capture inputs](../data/hokkaido-weekly-vintage-captures.csv) · [Regional controls](../data/japan-regional-sentinel-sources.csv) · [Regional supplemental sources](../data/hokkaido-sentinel-revision-sources.csv) · [Final workbook retrieval](../notes/audits/surveillance-audit-2013-2019.md#reproduce-the-tabulations)

```sh
python -B scripts/check_hokkaido_weekly_vintages.py \
  "$CAPTURES" "$PRELIMINARY_WEEKLY_CSVS" "$REGIONAL_INPUTS" "$FINAL_WORKBOOKS" \
  > results/hokkaido-weekly-vintages.json
```

Will can ask Hokkaido’s surveillance centre for the weekly aggregate count and reporting-site pairs as served to the public for 2018 W40, W41 and W51, especially the W51 edition replacing the 2 January view. Ask separately for the effective dates and reasons for data corrections, late submissions or changes to site designations. The archival timestamps record when the pages or CSVs were captured. Keep the pinned final week pairs for the primary retrospective comparison while first publication, exact revision dates and a prospective availability rule remain open. [Cutoff and reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
