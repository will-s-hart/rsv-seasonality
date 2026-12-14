# Puerto Rico birth occurrence and maternal residence, 2013–2019

12 December 2026 · Starting main `4d2ffbd2fdb42f5e0afb9dadc4c55dbebe63ddfa` · [Region 2 geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50)

The Puerto Rico Department of Health’s published total for births occurring on the island matches NCHS occurrence in 50 of 84 months. The largest monthly difference is in October 2019, with 1,837 local and 1,829 federal occurrences. August–December 2017 account for 20 of the 22 additional local occurrences that year. The table comparison identifies differences between published records. It leaves their cause and the source revision dates open. [Puerto Rico report catalogue](https://www.estadisticas.pr.gov/productos/informe-anual-estadisticas-vitales?77499388_page=4) · [NCHS release pins](../data/natality-sources.toml)

## Match the geography first

The Department of Health reports monthly births by occurrence and separately lists annual totals by maternal municipality. Excluding the local outside-Puerto Rico and unspecified rows leaves the counts assigned to a Puerto Rico municipality. The NCHS territory files distinguish occurrence territory from maternal residence territory. All recorded births to Puerto Rico residents in these seven files occurred in Puerto Rico. This comparison covers the reporting-territory files. Deliveries to Puerto Rico residents elsewhere require a separate exchange or coverage record. [Local table definitions and links](#sources-and-reproduction) · [Federal fixed-width layouts](2026-12-02_will_territorial_natality_replay.md)

| Year | Local occurrence | NCHS occurrence | Local outside PR | Local unspecified municipality | Local PR municipality | NCHS maternal residence | Local PR municipality minus federal residence |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2013 | 36,580 | 36,576 | 93 | 3 | 36,484 | 36,486 | −2 |
| 2014 | 34,495 | 34,507 | 73 | 0 | 34,422 | 34,434 | −12 |
| 2015 | 31,236 | 31,235 | 75 | 6 | 31,155 | 31,157 | −2 |
| 2016 | 28,326 | 28,326 | 69 | 3 | 28,254 | 28,257 | −3 |
| 2017 | 24,395 | 24,373 | 60 | 6 | 24,329 | 24,310 | +19 |
| 2018 | 21,486 | 21,482 | 47 | 12 | 21,427 | 21,424 | +3 |
| 2019 | 20,436 | 20,408 | 59 | 4 | 20,373 | 20,353 | +20 |

The occurrence counts match in every 2016 month, while the local annual municipality total is three below the federal resident count. In 2017 the difference shrinks from 85 when local occurrence is compared with federal residence, to 22 for the occurrence comparison, or 19 for local municipality versus federal residence. The linked 2017 denominator reports 24,381 occurrences on its separate vintage. It is 14 below the local report and eight above standalone NCHS. [2017 linked release verification](2026-12-10_will_usvi_2017_linked_occurrence_geography.md)

## Monthly differences in occurrence counts

| Year | Jan | Feb | Mar | Apr | May | Jun | Jul | Aug | Sep | Oct | Nov | Dec | Annual |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2013 | 0 | +1 | 0 | −1 | +1 | 0 | +1 | 0 | +1 | 0 | 0 | +1 | +4 |
| 2014 | 0 | 0 | −2 | −2 | −2 | −1 | −1 | −1 | 0 | 0 | 0 | −3 | −12 |
| 2015 | +1 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | +1 |
| 2016 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 2017 | 0 | +1 | +1 | 0 | 0 | 0 | 0 | +4 | +6 | +6 | +2 | +2 | +22 |
| 2018 | 0 | 0 | 0 | 0 | 0 | 0 | +1 | 0 | 0 | +1 | +1 | +1 | +4 |
| 2019 | +1 | +1 | 0 | +1 | +1 | 0 | 0 | +1 | +3 | +8 | +6 | +6 | +28 |

## Sources and reproduction

The official catalogue supplies complete PDFs for all three editions. The prior 2017–2020 source URL returned HTTP 503. Two captures of that URL contain the first 1 MiB and 5 MiB of the current complete PDF, respectively. Both prefixes match the complete 6,260,894-byte file, and their SHA-1 values match their Common Crawl capture records. The prefix evidence places those bytes in the archive by February and July 2025. The full archived file and its first publication date remain unverified. [February capture](https://web.archive.org/web/20250208220829id_/https://estadisticas.pr/files/Inventario/publicaciones/Informe%20de%20Estadisticas%20Vitales_Nacimientos%202017-2020.pdf) · [July capture](https://web.archive.org/web/20250717182141id_/https://www.estadisticas.pr/files/Inventario/publicaciones/Informe%20de%20Estadisticas%20Vitales_Nacimientos%202017-2020.pdf)

| Local report and filename for replay | PDF pages, one-based | Bytes | SHA-256 |
| --- | --- | ---: | --- |
| [`pr-local-2011-2014.pdf`](https://cdn.prod.website-files.com/68f911f0119e84487100c03a/695574666a35c3aa86c4910b_DS_InformeAnualEstadisticasVitales_2011-14_Nacimientos.pdf) | 54, 78, 80 | 7,377,847 | `86600c60166c7119deba8dde0d9140b387da154ce6947fb40b76591a86a056a7` |
| [`pr-local-2015-2016.pdf`](https://cdn.prod.website-files.com/68f911f0119e84487100c03a/695575a1e31354a45737df82_IAEV_Nacimientos_2015%20y%202016.pdf) | 41, 59, 61 | 5,418,411 | `c32c5099754b189878b669c25828d39c6c421822fcb24ca3a14839b605634893` |
| [`pr-local-2017-2020.pdf`](https://cdn.prod.website-files.com/68f911f0119e84487100c03a/69557671cabb30f8415bfc8e_Informe%20de%20Estadisticas%20Vitales_Nacimientos%202017-2020.pdf) | 41–42, 52, 55, 58, 70 | 6,260,894 | `7095fa00caa9c07474974159dd402fb6d174a53465839c1df80c26044749bac3` |

Poppler 25.03.0 (`pdftotext -f PAGE -l PAGE -layout FILE -`) and PyMuPDF 1.26.6 (`page.get_text(sort=True)`) agreed on the 84 monthly rows and on the annual totals and outside and unspecified municipality counts. In Tables 4.12, 4.7, 12 and 13, add the vaginal, caesarean and unspecified counts to check each printed monthly total. The annual sums reproduce the totals in the delivery-method-by-residence tables. The 2019 sex-by-residence table instead gives 20,435, with a footnote reporting one birth of unknown sex. Use the same delivery-method scope for the occurrence and municipality comparison. [2019 residence by delivery method p. 58](https://cdn.prod.website-files.com/68f911f0119e84487100c03a/69557671cabb30f8415bfc8e_Informe%20de%20Estadisticas%20Vitales_Nacimientos%202017-2020.pdf#page=58) · [Sex table footnote p. 70](https://cdn.prod.website-files.com/68f911f0119e84487100c03a/69557671cabb30f8415bfc8e_Informe%20de%20Estadisticas%20Vitales_Nacimientos%202017-2020.pdf#page=70)

Use the seven official `NatYYYYps.zip` files and the PPMd-decoded 2015 member described in the original replay. All matched the existing SHA-256 pins, single-member names, lengths and CRCs. The Python read verified each birth year and month and every fixed record width. An independent `awk` tally agreed on every Puerto Rico occurrence and maternal-residence month. With `member` set to the corresponding decoded text path, the tally below prints birth month, Puerto Rico occurrences and Puerto Rico residents in that order. [Pinned files and 2015 decoding](../notes/audits/territorial-natality-2013-2019.md#reproduce-the-monthly-tabulation)

```sh
# Use M=19 O=30 R=109 for 2013, and M=13 O=24 R=89 for 2014–2019.
LC_ALL=C awk -v M=13 -v O=24 -v R=89 '
  {
    month = substr($0, M, 2) + 0
    if (substr($0, O, 2) == "PR") occurrence[month]++
    if (substr($0, R, 2) == "PR") residence[month]++
  }
  END {
    for (month = 1; month <= 12; month++)
      printf "%02d,%d,%d\n", month, occurrence[month], residence[month]
  }
' "$member"
```

The NCHS monthly resident counts remain the verified starting point for any Puerto Rico demography sensitivity, subject to the scope decision. Will can request the dated local and federal month-by-residence and occurrence cross-tabs, including the rules for unspecified municipality and off-island exchanges. The largest occurrence differences to reconcile are August–December 2017 and September–December 2019. The five Virgin Islands maternal-residence years and the historical Region 2 PCR reporting footprint remain open. [Territorial coverage audit](../notes/audits/territorial-natality-2013-2019.md) · [Current geography decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)
