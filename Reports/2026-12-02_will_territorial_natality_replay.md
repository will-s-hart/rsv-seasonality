# Verified Puerto Rico and U.S. Virgin Islands birth months

2 December 2026 · Run starting commit `1c12d8c57f96e5c9898887b272c49446321777e8` · Branch parent `bc387919a43f329712d46a9e6cd3e530d26a4701`

The runner recovered all seven NCHS territory archives and verified the seven pinned annual controls. Puerto Rico has 84 maternal-residence months for 2013–2019. The U.S. Virgin Islands has 24 months for 2015–2016. All nine annual sums match the final residence tables. Other U.S. Virgin Islands years contain 26 records for births in Puerto Rico and have no occurrence records from the Islands. The replay keeps those 60 month cells unavailable. [Coverage and reproducibility](../notes/audits/territorial-natality-2013-2019.md).

The 2015 ZIP required libarchive to decode its PPMd member. I verified the decoded file's size, CRC and SHA-256. The archive scan and a separate fixed-column tally agreed on the monthly counts. Will can use the Puerto Rico months in a scope sensitivity after the joint geography decision. Full HHS Region 2 coverage still requires the missing U.S. Virgin Islands inputs. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#natality-source-audit).
