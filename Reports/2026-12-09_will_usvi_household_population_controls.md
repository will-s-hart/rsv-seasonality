# Virgin Islands household population and age estimates, 2012–2015

9 December 2026 · [Region 2 scope #50](https://github.com/will-s-hart/rsv-seasonality/issues/50) · Starting main `ee2875d950921e05af75dc4ef6894bddb791ac33`

The University of the Virgin Islands household surveys provide territorial and district estimates for the December 2012 opening year and the first three training years. The territorial estimates for ages 0–4 are 16.38–37.81% below the same calendar year’s July 1 Census International Database (IDB) estimates. The all-age survey estimates are within 1.92% of IDB in those years. The two sources give materially different child shares even where their all-age totals are close. [Published survey catalogue](https://web.archive.org/web/20250421152338id_/https://www.uvi.edu/research/eastern-caribbean-center/documents.html) · [Pinned IDB release and local verification](../notes/audits/demographic-sources-2013-2019.md#us-virgin-islands)

| Survey reference date | Survey total | Survey ages 0–4 | St. Croix ages 0–4 | St. Thomas and St. John ages 0–4 | IDB July 1 total | IDB July 1 ages 0–4 | Survey ages 0–4 vs IDB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 April 2012 | 105,080 | 6,061 | 2,859 | 3,202 | 105,293 | 7,580 | −20.04% |
| 1 April 2013 | 104,760 | 5,459 | 3,050 | 2,410 | 103,173 | 7,064 | −22.72% |
| 1 April 2014 | 102,007 | 4,110 | 2,297 | 1,813 | 101,004 | 6,609 | −37.81% |
| 1 October 2015 | 100,768 | 5,241 | 2,674 | 2,567 | 98,875 | 6,268 | −16.38% |

Appendix B dates interviewing to the fourth quarter in each year. Appendix C identifies the April 1 reference day in 2012–2014 and October 1 in 2015, with a two-month current-residence rule and a sample of households. The survey and IDB comparisons are by calendar year. The surveyed age counts carry sampling uncertainty and refer to the survey population and reference date. The separate all-age district estimates sum to one person more than the published territorial total in 2013 and 2014. The same one-person difference occurs for ages 0–4 in 2013. The table preserves the published territorial cells.

The annual indicators through 2019 and the July 2022 edition both reproduce all eight survey all-age district estimates. Their territorial rows equal the district sums in 2013 and 2014, one person above the corresponding survey cells. The earlier table explicitly calls its 2016–2019 population figures estimates. The July 2022 table gives the same four values and its note identifies 2016–2017 as estimates. The aggregate indicator totals and household survey tables provide overlapping evidence for 2012–2015. [Annual indicators through 2019, p. 1](https://usviber.org/wp-content/uploads/2022/04/ECON19.pdf#page=1) · [July 2022 annual indicators, pp. 1–2](https://usviber.org/wp-content/uploads/2022/12/econ-21.pdf#page=1)

## Verification

Each complete university PDF matched its archive capture’s payload digest. Alternate complete 2013 and 2014 captures matched byte for byte. Poppler and MuPDF independently reproduced the table numbers, the reference-day wording and the two BER indicator rows. The November 2026 IDB archive matched the existing SHA-256 pin. The repository’s IDB check reproduced all seven pilot years against the same release’s single-year ages. For 2012, summing the 101 both-sex ages and the first five ages independently reproduced the all-age and ages 0–4 totals. Each age also reconciled with the sum of the two component sex records. [Existing IDB command](../notes/audits/demographic-sources-2013-2019.md#us-virgin-islands)

| University PDF and table location | Reference rule PDF pages | SHA-256 |
| --- | --- | --- |
| [2012 survey, PDF p. 17](https://web.archive.org/web/20220710032507id_/https://www.uvi.edu/files/documents/Research_and_Public_Service/ECC/2012%20VI%20Community%20Survey.pdf#page=17) | 271–272 | `41d80ba71a928272a287d0232c69d905019cf1e7d925674c316b3b28c90ca010` |
| [2013 survey, PDF p. 16](https://web.archive.org/web/20221011200850id_/https://www.uvi.edu/files/documents/Research_and_Public_Service/ECC/SRI/VICS%202013.pdf#page=16) | 271–272 | `e2f56cb88be8ff4c9112875f2f1a7871af5beab3ea1151755fc68484c18a8de9` |
| [2014 survey, PDF p. 16](https://web.archive.org/web/20220308094459id_/https://www.uvi.edu/files/documents/Research_and_Public_Service/ECC/SRI/VI%20Community%20Survey%202014.pdf#page=16) | 271–272 | `692a50a45ff379e53776b68e21f9285b58844458b5b6df6e863a6a49d945180f` |
| [2015 survey, PDF p. 16](https://web.archive.org/web/20220301205141id_/https://www.uvi.edu/files/documents/Research_and_Public_Service/ECC/SRI/2015%20Virgin%20Islands%20Community%20Survey.pdf#page=16) | 269–270 | `7b8587a5cd2a4eea53b8d7ecee3136e41740885ad0c297af6ebe5a4aa0dd57e5` |

Will can ask the Eastern Caribbean Center and the Bureau of Economic Research for the age-estimate standard errors, group-quarters and weighting definitions, and the comparable 2016–2019 district age tables or projection method. Will and Torkel can then decide which denominator sensitivity, if any, is supported for a conditional Region 2 analysis. Monthly maternal-residence births and the NREVSS catchment still need separate evidence. [Region 2 scope and steering decision](https://github.com/will-s-hart/rsv-seasonality/issues/50#issuecomment-7457106083)
