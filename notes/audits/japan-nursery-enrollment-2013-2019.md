# October nursery enrollment in Hokkaido and Okinawa

The annual Survey of Social Welfare Institutions publishes age-specific nursery enrollment for both pilot prefectures from 2013 through 2019. The seven H12 editions support description within three periods that share a facility definition and measurement method. Changes in the covered facilities in 2015 and in the survey estimation in 2018 make a single seven-year trend unsuitable. The source measures enrollment at one annual reference date in covered facilities. Weekly attendance and children's contacts require separate evidence. [Source manifests and checksums](../../data/japan-nursery-enrollment-sources.csv)

## Source scope

| Survey year | Main day-nursery category | Other childcare category | Measurement and geography |
| --- | --- | --- | --- |
| 2013–2014 | Nurseries, with two certified child-center subsets listed again within the total | Field absent from H12 | Active facilities with returned forms. Prefecture rows exclude designated and core cities shown separately. |
| 2015–2017 | Ordinary nurseries, nursery-type certified child centers, and integrated nursery-kindergarten certified child centers | Small-scale childcare facilities | Active facilities with returned forms. Prefecture rows exclude separately listed cities. The 2016 table excludes facilities with unknown enrollment. |
| 2018–2019 | Same three day-nursery types as 2015–2017 | Regional childcare including small-scale, family-based, home-visit and employer-based facilities | Whole prefectures. Ordinary nurseries moved to stratified sampling. The published estimates also expand returns to cover nonresponse in services still enumerated. |

H12 is an October 1 survey table. The 2017–2019 editions explicitly refer to children enrolled at the end of September. The 2014 and 2018 nursery questionnaires use completed age on September 30. The 2018 form assigns children with type 3 childcare certification who turned three during the fiscal year to age two. It excludes children enrolled in the kindergarten component of nursery-type centers under type 1 certification. H12 publishes ages 0 through 5 separately and a bin for age 6 and above. The 2013–2014 editions also carry an unknown-age bin. The survey counts children at facilities, so a resident coverage estimate would need compatible age, date and geography plus evidence on children attending outside their home prefecture. The separate April administrative series uses a different reference date and scope. [2013 implementation notice](https://www.mhlw.go.jp/web/t_doc?dataId=00tb9238&dataType=1) · [2014 questionnaire](https://www.mhlw.go.jp/seisakunitsuite/soshiki/toukei/dl/tp140818-03-D.pdf) · [2015 implementation notice](https://www.mhlw.go.jp/web/t_doc?dataId=00tc1648&dataType=1) · [2018 questionnaire, item 2](https://www.mhlw.go.jp/toukei/chousahyo/H30hoiku.pdf#page=1) · [MHLW survey listings](https://www.mhlw.go.jp/toukei/list/)

Beginning in 2018, MHLW stratified ordinary nursery facilities by service, prefecture and facility size and enumerated newly opened facilities. It used counts of active facilities from the basic questionnaire to expand detailed questionnaire responses. The method also applies expansion factors to non-sampled services. MHLW specifically cautions about comparing earlier figures, which had no adjustment for missing returns. The target precision in its design document concerns staff counts. The sources checked supply no corresponding precision estimate for the individual enrollment ages. [MHLW sampling, estimation and comparability guidance](https://www.mhlw.go.jp/toukei/list/dl/23-22suikei.pdf)

## Whole-prefecture enrollment

For 2013–2017 add the Sapporo, Asahikawa and Hakodate rows to Hokkaido and the Naha row to Okinawa. Those cities are included in the prefecture rows from 2018. Compare the age 0 and 1 sum with the total in the same facility category, area and edition. Population coverage is a separate quantity.

| October edition | Hokkaido age 0–1 / total in day nurseries | Okinawa age 0–1 / total in day nurseries | Other care group, Hokkaido total / Okinawa total |
| --- | ---: | ---: | ---: |
| 2013 | 10,328 / 66,763 | 6,938 / 33,448 | Field absent |
| 2014 | 10,852 / 68,452 | 7,403 / 35,789 | Field absent |
| 2015 | 11,581 / 70,802 | 7,731 / 36,563 | Small-scale, 1,023 / — |
| 2016 | 11,947 / 70,119 | 8,155 / 40,138 | Small-scale, 1,201 / 928 |
| 2017 | 12,693 / 73,231 | 9,123 / 43,946 | Small-scale, 1,573 / 1,506 |
| 2018 | 13,725 / 76,931 | 9,420 / 49,026 | Regional, 2,728 / 3,307 |
| 2019 | 12,674 / 76,397 | 9,336 / 50,444 | Regional, 3,301 / 3,327 |

Hokkaido's 2013 nursery total includes 81 enrollments with unknown age. The 2015 Okinawa small-scale cells are all dashes in H12 and the Statistical Yearbook. Preserve the publisher's dash in extracts, including when every constituent city or prefecture cell is dashed.

The 2013 national and two pilot totals match the Yearbook to its published nearest-thousand precision. MHLW's separate 2013 summary confirms the exact national count of 2,185,166. All 213 matched 2014–2019 Yearbook control cells, including the Okinawa dashes, agree at their published precision. This includes both categories in all 48 area rows in 2018 and 2019. The Yearbook republishes results from the same survey and supplies a cross-publication check on extraction and geography. [2013 MHLW summary](https://www.mhlw.go.jp/toukei/saikin/hw/fukushi/13/dl/gaikyo.pdf) · [2018 Yearbook table 25-3](https://www.stat.go.jp/data/nenkan/70nenkan/zenbun/jp70/book/pageindices/index637.html) · [2019 Yearbook table 25-3](https://www.stat.go.jp/data/nenkan/71nenkan/zenbun/jp71/book/pageindices/index645.html)

Through 2017 the published national age and total cells reconcile exactly with the sum of disjoint jurisdictions. In 2018 and 2019 some estimated cells differ slightly from sums of the displayed components. For the two audited categories the national age and total residuals are at most five children in absolute value. The 2018 national day-nursery total, 2,535,964, is three below the sum of the prefecture totals. The 2019 total is 2,586,393 and matches the prefecture sum. Keep the published estimates at each resolution.

## Replay and next use

Download the fourteen original files in the [manifest](../../data/japan-nursery-enrollment-sources.csv) to an ignored local directory using the listed filenames. The filenames distinguish annual H12 downloads even though e-Stat returns the same native basename. Install the project's Excel readers from [requirements-demography.txt](../../scripts/requirements-demography.txt). Run from the repository root.

```sh
python -B scripts/check_japan_nursery_enrollment.py /path/to/originals
```

The script verifies the digests, cross-checks the original control workbooks, and emits 36 annual area and category records with source age groups and reconciliation residuals. The original files remain under the publishers' terms. [e-Stat terms](https://www.e-stat.go.jp/en/terms-of-use) · [Statistics Bureau terms](https://www.stat.go.jp/english/info/riyou.html)

Will can use these data as descriptive annual enrollment context within the documented periods. A weekly behavioral comparison still needs dated local childcare calendars and independent information on how facilities and families used them.
