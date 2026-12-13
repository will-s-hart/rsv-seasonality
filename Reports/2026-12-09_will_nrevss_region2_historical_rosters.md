# Historical NREVSS participating laboratories in Region 2

9 December 2026 · Starting GitHub main `73e6ed7b25fd0f50dbc6cb38a7e0c9f10d1779b2` · [Geography issue #50](https://github.com/will-s-hart/rsv-seasonality/issues/50)

Eight archived CDC participating-laboratory pages list facilities in **New Jersey and New York**, with zero entries for Puerto Rico or the U.S. Virgin Islands. Five dated print rosters independently reproduce the two states’ lists. The December 2018 edition explicitly covers the 2018–19 surveillance year and lists nine New Jersey and seven New York facilities. The two versions labeled 2015–16 contain 19 and 25 entries, so the published participating roster can change within a named surveillance year. The export’s contributor records are needed to establish RSV PCR eligibility and each contributor’s weekly test share. [2018–19 web roster](https://web.archive.org/web/20190615123500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) · [2018–19 print roster, pp. 6–7](https://web.archive.org/web/20190619014841id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf#page=6)

| Listed update | Printed surveillance year | New Jersey entries | New York entries | Archived sources |
| --- | --- | ---: | ---: | --- |
| 2 Mar 2011 | — | 10 | 28 | [March 2013 capture](https://web.archive.org/web/20130331023751id_/http://www.cdc.gov/surveillance/nrevss/labs/list.html) · [December 2014 capture](https://web.archive.org/web/20141216091857id_/http://www.cdc.gov:80/surveillance/nrevss/labs/list.html) |
| 12 Jan 2015 | — | 5 | 11 | [Web](https://web.archive.org/web/20150123025608id_/http://www.cdc.gov:80/surveillance/nrevss/labs/list.html) |
| 11 Aug 2015 | 2015–16 | 7 | 12 | [Web](https://web.archive.org/web/20160216195945id_/http://www.cdc.gov:80/surveillance/nrevss/labs/list.html) · [Print, pp. 10–11](https://web.archive.org/web/20150910191520id_/http://www.cdc.gov/surveillance/nrevss/labs/list.pdf#page=10) |
| 27 May 2016 | 2015–16 | 10 | 15 | [Web](https://web.archive.org/web/20170128114001id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) · [Print, pp. 10–11](https://web.archive.org/web/20170211171500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf#page=10) |
| 9 Apr 2018 | 2017–18 | 11 | 11 | [Web](https://web.archive.org/web/20180626050143id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) · [Print, pp. 6–7](https://web.archive.org/web/20180630092927id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf#page=6) |
| 3 Dec 2018 | 2018–19 | 9 | 7 | [Web](https://web.archive.org/web/20190615123500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) · [Print, pp. 6–7](https://web.archive.org/web/20190619014841id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf#page=6) |
| 25 Oct 2019 | 2019–20 | 10 | 8 | [Web](https://web.archive.org/web/20200311233415id_/https://www.cdc.gov/surveillance/nrevss/labs/list.html) · [Print](https://web.archive.org/web/20201020080843id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) |

The December 2018 roster lists Hackensack Meridian Health, JB McGuire-Dix-Lakehurst, New Jersey Public Health and Environmental Laboratories, Our Lady of Lourdes Medical Center, St. Joseph’s Regional Medical Center, St. Joseph’s Wayne Hospital, Trinitas RMC, Valley Hospital and Virtua Memorial Hospital of Burlington in New Jersey. It lists Albany Medical Center, Bellevue Hospital Center, Catskill Regional Medical Center, Ft Drum, Lab Alliance of Central New York, NY Presbyterian Hospital–Weill Cornell Medical Center and Upstate Medical University in New York. The New Jersey entries in the two 2015–16 versions increase by three. In New York, four names enter and Vassar Brothers Medical Center drops from the list, raising the count by three. The 2013 and 2014 archive pages retain the update date of March 2011, and their New Jersey and New York listings agree. They document a roster visible at both captures without assigning coverage to either surveillance year. [May 2016 print revision](https://web.archive.org/web/20170211171500id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf) · [December 2018 print roster](https://web.archive.org/web/20190619014841id_/https://www.cdc.gov/surveillance/nrevss/labs/list.pdf)

The June 2018 and April 2019 RSV trend indexes label the display “New York HHS Region 2” and provide separate PCR and antigen tables. The 2018 MMWR names New Jersey and New York for its selected consistent reporters, while the official HHS jurisdiction includes both territories. The CDC registration guide tells submitting facilities to omit specimens referred to a participating reference laboratory. Patients can therefore enter a regional series through a different reporting location. The dated rosters document named network participation, and the seasonal publication documents its selected study footprint. Will can request the published export’s assay-by-week laboratory eligibility, submission geography, and referral rule for the listed laboratories and both territories. That evidence can establish the relevant geography before a Region 2 weather or demographic sensitivity. [June 2018 RSV trend index](https://web.archive.org/web/20180626050030id_/https://www.cdc.gov/surveillance/nrevss/rsv/hhsregion.html) · [April 2019 RSV trend index](https://web.archive.org/web/20190423170257id_/https://www.cdc.gov/surveillance/nrevss/rsv/hhsregion.html) · [MMWR Table 1](https://www.cdc.gov/mmwr/volumes/67/wr/mm6702a4.htm#T1_down) · [HHS Region 2 jurisdictions](https://www.hhs.gov/about/agencies/iea/regional-offices/region-2/index.html) · [NREVSS reporting guide](https://nrevss.cdc.gov/howto.aspx)

## Source verification

The archive response timestamps matched the requested captures. The original HTTP bodies matched all 15 archive index digests below. HTML headings and list items yielded the state-by-state counts. Independent PyMuPDF and Poppler extractions reproduced each of the five paired print rosters, matching all 100 New Jersey and New York entries after normalizing punctuation and spacing. The archive’s RSV index pages were checked for display and assay labels.

To replay, download the linked `id_` URLs with `Accept-Encoding: identity` and compare the response `Memento-Datetime` and base32 SHA-1 of the payload. Decode any gzip payload after checking the digest. Count list entries under the New Jersey and New York headers in the HTML. In each PDF extraction, count institution lines ending in `, NJ` or `, NY` and compare the complete names and cities with the HTML lists. Check the full rosters for both territory names.

| Capture UTC | Format | Archive payload digest, base32 SHA-1 |
| --- | --- | --- |
| `20130331023751` | Roster HTML | `P3SX6FOWZENJY22SVOCSOHQCKA4WVXU7` |
| `20141216091857` | Roster HTML | `SOCHMCTSSLQVPC46YAP5QUYYOFNLYYHN` |
| `20150123025608` | Roster HTML | `5EGB56RGJ3Z6NMS2ENHTLK7BS6Y4BOS7` |
| `20150910191520` | Roster PDF | `JJAWIY2I5OWNNYULJJ6LYV3KRY4SKTJL` |
| `20160216195945` | Roster HTML | `ZG2FECEXYXRU2QP35JV4RQR2WJUN4HVA` |
| `20170128114001` | Roster HTML | `WVFZB6JET6ZN7R234AGK3JDZLVGLKTTQ` |
| `20170211171500` | Roster PDF | `MA3OZ7NSMYTPEOMTI7YORFGYXSHCJVDV` |
| `20180626050030` | RSV index HTML | `2PQWTRYPV3SDVGPZK7ISVQ67AYXUQNGK` |
| `20180626050143` | Roster HTML | `BOU5WJEDWWNXBXFCOESTY3O3CNJFJW6G` |
| `20180630092927` | Roster PDF | `JAHBNDKKUR2DAXAAQCYDDPRU5I66WWWY` |
| `20190423170257` | RSV index HTML | `OF65TVBUR3RIXPFRY3SMHB4FTLI7V5P2` |
| `20190615123500` | Roster HTML | `7U2Y54SI5XJ543E7GVXL6B7AYM26CSVD` |
| `20190619014841` | Roster PDF | `XEJJ6QQGMCMTRLZHEXZU7L7TG2IYSC7I` |
| `20200311233415` | Roster HTML | `5WV2V2LH45S33ERMQLGZFBHWV2KJQAH7` |
| `20201020080843` | Roster PDF | `BJOH24CNYDSKL3NSJEW3XV4Q3NEJXBH7` |
