# Changes to CDC PCR chart values across the 2016 and 2017 cutoffs

11 December 2026 · [Starting main](https://github.com/will-s-hart/rsv-seasonality/commit/50b69589de74d9ca2143550a1480ca4233565767) · [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)

Later CDC chart editions change nine of 142 shared HHS Region 1 and 5 PCR test-average labels beyond the combined image-reading tolerance. Six of those changes occur on dates inside both chart windows. In Region 5 the December 2017 chart and June 2018 chart differ as early as 28 October 2017, five weeks before the December chart's endpoint. Restricting the June chart to dates displayed in December would still substitute revised values. The primary retrospective panel retains the pinned weekly export. [Cutoff chart dates](2026-12-11_will_nrevss_pcr_cutoff_chart_availability.md) · [December 2017 source record](2026-12-10_will_nrevss_december_2017_pcr_graphics.md)

| Compared chart editions | HHS region | Shared dates | Interior dates in both | Changes beyond tolerance, all / interior | Earlier endpoint in the two charts, approximate tests |
| --- | ---: | ---: | ---: | ---: | --- |
| December 2016 and January 2017 | 1 | 47 | 45 | 0 / 0 | 10 December 2016 · 472 → 477 |
| December 2016 and January 2017 | 5 | 47 | 45 | 2 / 1 | 10 December 2016 · 2,638 → 2,922 |
| December 2017 and June 2018 | 1 | 24 | 22 | 1 / 0 | 2 December 2017 · 776 → 838 |
| December 2017 and June 2018 | 5 | 24 | 22 | 6 / 5 | 2 December 2017 · 2,469 → 3,591 |

The first chart pair shares dates from 23 January through 10 December 2016. Region 5's interior change is on 3 December, from about 2,596 to 2,794 tests. The second pair shares dates from 24 June through 2 December 2017. The five Region 5 interior changes are 28 October and 4, 11, 18 and 25 November. The bounds allow two vertical pixels of reading error on each chart and sum the two allowances in test units. The combined tolerance is 8.51 and 56.74 tests in Regions 1 and 5 for the first pair and 21.96 and 106.82 for the second. The comparisons use displayed test averages. Identifying the responsible native weeks, contributor sets and processing rules requires the production inputs. [Chart replay](../scripts/check_nrevss_hhs_pcr_cutoff_revisions.py)

## Recovered CDC index pages

Three Common Crawl response bodies preserve the CDC HHS trend page with the same separately linked PCR PNG and numeric HTML table for each pilot region. The 9 December 2016 page describes the centered three-week average and reporting delays seven calendar dates before the existing 16 December Wayback index capture. The 19 January 2017 page matches the 28 January Wayback index byte for byte. The 17 January 2018 page describes the predecessor, center and successor explicitly and retains those legacy PCR links. These captures date the index text and links. The dated bodies of the linked interim chart and table editions remain open. [Prior Wayback index receipts](../data/nrevss-hhs-pcr-cutoff-chart-captures.csv)

| CDC index capture UTC | WARC compressed byte range, inclusive | Payload SHA-1, base32 | HTML SHA-256 | WARC file |
| --- | --- | --- | --- | --- |
| 2016-12-09 15:31:16 | 378748370–378758848 | `MDLWXTCAAQR452YGJI4XCAKOMQO3EEF4` | `94bde6fe9f3795072d17078db9ca37933109eae25085d37b29843429073d5e11` | [CC-MAIN-2016-50](https://data.commoncrawl.org/crawl-data/CC-MAIN-2016-50/segments/1480698542712.49/warc/CC-MAIN-20161202170902-00453-ip-10-31-129-80.ec2.internal.warc.gz) |
| 2017-01-19 02:46:14 | 893510867–893521663 | `QNADJDRYM23LZR5AGMMI43BTV2Q4FT3M` | `756b741ed8a14b205b23ae431b104b5ed7d74253008380675fd74a3963c975c6` | [CC-MAIN-2017-04](https://data.commoncrawl.org/crawl-data/CC-MAIN-2017-04/segments/1484560280425.43/warc/CC-MAIN-20170116095120-00122-ip-10-171-10-70.ec2.internal.warc.gz) |
| 2018-01-17 23:02:20 | 912120399–912130766 | `2CGLIQMHGL4HPIQWWXIXVCXF7JO46RG5` | `5b892db729a84adf16c3eafac7b43d24ddedda2fb2e703af9fe8bd12040a239e` | [CC-MAIN-2018-05](https://data.commoncrawl.org/crawl-data/CC-MAIN-2018-05/segments/1516084886979.9/warc/CC-MAIN-20180117212700-20180117232700-00228.warc.gz) |

The search API returned intermittent errors. I fetched the exact compressed index blocks that bracket the `gov,cdc)/surveillance/nrevss/` prefix in the four crawls around the cutoffs. The blocks contain 246 matching path records, with 62, 114, 10 and 60 rows, respectively. The two regions' linked PCR graphics and tables have no records in those four index blocks. Coverage is limited to those crawl dates and legacy URLs. The lower-case `rsvhhs1.htm` and `rsvhhs5.htm` links are the separate antigen tables, as the captured CDC HTML identifies. [December 2016 index block](https://data.commoncrawl.org/cc-index/collections/CC-MAIN-2016-50/indexes/cdx-00203.gz) · [January 2017 index block](https://data.commoncrawl.org/cc-index/collections/CC-MAIN-2017-04/indexes/cdx-00200.gz) · [December 2017 index block](https://data.commoncrawl.org/cc-index/collections/CC-MAIN-2017-51/indexes/cdx-00206.gz) · [January 2018 index block](https://data.commoncrawl.org/cc-index/collections/CC-MAIN-2018-05/indexes/cdx-00197.gz)

The inclusive compressed byte ranges for those four blocks are `296548743–296729117`, `203294198–203420852`, `265647872–265812279` and `242745808–242885643`, in that order. For each recovered WARC body, use its byte range, decompress the member, and check its WARC date, target URI, HTTP status and payload digest before comparing the HTML. Curl and Python retrieved the same payloads. Independent HTML parses found both sets of PCR links in all three pages.

## Chart verification

The two committed capture receipts provide the eight PNG URLs, times and SHA-256 values. Save the graphics for December 2016, January and December 2017, and June 2018 as `YYYYMMDDhhmmss.png` under a scratch directory. With Pillow installed, run the checker on that directory. Its output is the 142-row CSV with SHA-256 `b5e6d412059cc80bc23f3d70145878db20928b5d39c2ca77c77f9ebe5b75cbd6`. A separate ImageMagick decode reproduced the positions and heights of all 414 bars. The published numeric cross-checks for December 2016 and June 2018 establish the chart scales used in the comparison. [Cutoff chart receipt](../data/nrevss-hhs-pcr-cutoff-chart-captures.csv) · [December 2017 graphic receipt](../data/nrevss-hhs-pcr-december-2017-graphics.csv)

```sh
python3 -B scripts/check_nrevss_hhs_pcr_cutoff_revisions.py "$chart_dir" > "$chart_dir/cutoff-revisions.csv"
```

Will can request the original file editions behind the dated index URLs, the week-by-assay contributor sets for the nine changed centers, and the first-release and correction timestamps for the unsmoothed PCR test, detection and flag records. The availability rule remains a joint decision once those records and contemporaneous predictor releases are available. [Reporting issue #34](https://github.com/will-s-hart/rsv-seasonality/issues/34)
