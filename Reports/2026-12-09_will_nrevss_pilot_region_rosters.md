# Verify dated NREVSS rosters for the pilot US regions

9 December 2026 · Starting GitHub main `7c7ad93a9adf613f1f47c0973d735fbf65a53737` · [Reporting rules #34](https://github.com/will-s-hart/rsv-seasonality/issues/34) · [Pilot release #108](https://github.com/will-s-hart/rsv-seasonality/issues/108)

The October 2019 CDC roster lists **45 entries in HHS Region 5**, while the later CDC RSV analysis reports **51 qualifying laboratories** for that surveillance season. The roster counts a Wisconsin reporting network as one entry and says it includes reports from more than 100 clinical sites. Two different 2015–16 editions list 51 and 57 Region 5 entries. The regional weekly PCR panel still needs an assay-specific contributor crosswalk. [October 2019 print roster](https://web.archive.org/web/20201020080843id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) · [CDC RSV analysis table and eligibility footnote](https://www.cdc.gov/mmwr/volumes/72/wr/mm7214a1.htm#T1_down)

## Listed entries and seasonal laboratory counts

| Roster update | Roster label | Region 1 entries | Region 5 entries | Region 1 / 5 labs in later CDC RSV analysis |
| --- | --- | ---: | ---: | ---: |
| 2 March 2011, visible March 2013 and December 2014 | Unspecified | 29 | 88 | — |
| 12 January 2015 | Unspecified | 22 | 47 | — |
| 11 August 2015 | 2015–16 | 24 | 51 | — |
| 27 May 2016 | 2015–16 | 28 | 57 | — |
| 9 April 2018 | 2017–18 | 23 | 51 | 9 / 33 |
| 3 December 2018 | 2018–19 | 22 | 47 | 10 / 35 |
| 25 October 2019 | 2019–20 | 20 | 45 | 12 / 51 |

The two captures of the March 2011 edition have identical entries within the pilot regions. That edition and the May 2016 edition each print two identical Milwaukee entries for Children’s Hospital of Wisconsin. The table retains both rows as printed. In the two 2015–16 editions, the Wisconsin network label says it includes reports from more than 80 clinical sites. In each available 2017–18 through 2019–20 edition it says more than 100. The network label supplies no weekly shares by site or indication of which constituent sites supplied RSV PCR. [August 2015 print roster](https://web.archive.org/web/20150910191520id_/http://www.cdc.gov/surveillance/nrevss/labs/list.pdf) · [May 2016 print roster](https://web.archive.org/web/20170211171500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) · [April 2018 print roster](https://web.archive.org/web/20180630092927id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf)

Region 1 includes Connecticut, Maine, Massachusetts, New Hampshire, Rhode Island and Vermont. Region 5 includes Illinois, Indiana, Michigan, Minnesota, Ohio and Wisconsin. The October 2019 roster has no New Hampshire entry. CDC’s receiving guidance instructs sending facilities to omit specimens sent to participating reference laboratories and asks reference laboratories to report out-of-state specimens to the programme. [HHS regions](https://www.hhs.gov/about/agencies/iea/regional-offices/index.html) · [NREVSS reporting guide](https://nrevss.cdc.gov/howto.aspx)

Will can ask CDC what the `52kb-ccu2` export counted as a reporting entity each week, whether the Wisconsin network’s constituent sites appeared separately in the later analysis, and whether facility locations or specimen origins determined region assignment for referrals. An anonymized crosswalk with assay, native week, included tests and detections, and parent reporting unit would let Will verify the stable-cohort denominators. Torkel can continue using the frozen resident-weighted weather as a location-level exposure until a reporting footprint can be validated. [Pinned historical PCR release](https://data.cdc.gov/d/52kb-ccu2) · [Pilot weighting](../notes/data-sources.md#check-the-first-daily-weather-join)

## Verify the roster sources

The scheduled runner verified eight archived HTML payloads and five print rosters against their archive digests and capture dates. It extracted the HTML list items under the 12 state headings and independently read the PDFs with Poppler and PyMuPDF. Both PDF extracts matched all 368 corresponding pilot-region entries, including the duplicate Wisconsin row in May 2016. The comparison normalized whitespace and punctuation, separated the Wisconsin network annotation from its facility label, and reconciled the May 2016 Ann Arbor HTML suffix `MIA` to the print suffix `MI`. The original archive snapshots document the displayed rosters. The CDC analysis separately documents its season-specific RSV cohort.

Download the exact archive links with `Accept-Encoding: identity`. Check `Memento-Datetime` and the base32 SHA-1 of each archived payload before decoding gzip if present. In the HTML count each list item following a state heading, keeping duplicates. In the print extraction select institution lines ending in one of the 12 state abbreviations, allowing the Wisconsin network annotation after `WI`. Read each update and season label from the source header and match the MMWR counts against the published source table.

| Capture | Representation | Archive payload SHA-1, base32 |
| --- | --- | --- |
| [2013-03-31](https://web.archive.org/web/20130331023751id_/http://www.cdc.gov/surveillance/nrevss/labs/list.html) | HTML | `P3SX6FOWZENJY22SVOCSOHQCKA4WVXU7` |
| [2014-12-16](https://web.archive.org/web/20141216091857id_/http://www.cdc.gov:80/surveillance/nrevss/labs/list.html) | HTML | `SOCHMCTSSLQVPC46YAP5QUYYOFNLYYHN` |
| [2015-01-23](https://web.archive.org/web/20150123025608id_/http://www.cdc.gov:80/surveillance/nrevss/labs/list.html) | HTML | `5EGB56RGJ3Z6NMS2ENHTLK7BS6Y4BOS7` |
| [2015-09-10](https://web.archive.org/web/20150910191520id_/http://www.cdc.gov/surveillance/nrevss/labs/list.pdf) | PDF | `JJAWIY2I5OWNNYULJJ6LYV3KRY4SKTJL` |
| [2016-02-16](https://web.archive.org/web/20160216195945id_/http://www.cdc.gov:80/surveillance/nrevss/labs/list.html) | HTML | `ZG2FECEXYXRU2QP35JV4RQR2WJUN4HVA` |
| [2017-01-28](https://web.archive.org/web/20170128114001id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) | HTML | `WVFZB6JET6ZN7R234AGK3JDZLVGLKTTQ` |
| [2017-02-11](https://web.archive.org/web/20170211171500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) | PDF | `MA3OZ7NSMYTPEOMTI7YORFGYXSHCJVDV` |
| [2018-06-26](https://web.archive.org/web/20180626050143id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) | HTML | `BOU5WJEDWWNXBXFCOESTY3O3CNJFJW6G` |
| [2018-06-30](https://web.archive.org/web/20180630092927id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) | PDF | `JAHBNDKKUR2DAXAAQCYDDPRU5I66WWWY` |
| [2019-06-15](https://web.archive.org/web/20190615123500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) | HTML | `7U2Y54SI5XJ543E7GVXL6B7AYM26CSVD` |
| [2019-06-19](https://web.archive.org/web/20190619014841id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) | PDF | `XEJJ6QQGMCMTRLZHEXZU7L7TG2IYSC7I` |
| [2020-03-11](https://web.archive.org/web/20200311233415id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) | HTML | `5WV2V2LH45S33ERMQLGZFBHWV2KJQAH7` |
| [2020-10-20](https://web.archive.org/web/20201020080843id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) | PDF | `BJOH24CNYDSKL3NSJEW3XV4Q3NEJXBH7` |
