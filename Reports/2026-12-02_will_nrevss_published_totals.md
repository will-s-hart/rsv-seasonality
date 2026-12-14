# Published NREVSS PCR denominator check

2 December 2026 · Starting commit `1c12d8c57f96e5c9898887b272c49446321777e8`

Seven of fourteen regional PCR test totals match exactly across the pinned CDC export and the screened MMWR table for 2017–18 and 2018–19. Both totals match in Regions 1 and 2. The public-use totals for Region 5 exceed the MMWR table by 857 and 1,781 tests, respectively. Grouping the SHA-256-verified export by its native season field and selecting by the independently reconstructed Saturday dates gave the same totals. [Source audit and complete table](../notes/audits/surveillance-audit-2013-2019.md#published-pcr-test-totals)

Both products come from NREVSS. The comparison checks seasonal denominators and leaves lab identities, weekly reporting overlap and potential release revisions unresolved. The source audit records the historical contributor and eligibility summaries needed for the next check. [Analysis plan](../notes/archive/analysis-plan-2026-12-14.md#annual-nrevss-reported-pcr-positivity)

A fresh download from CDC returned 10,313 rows and matched the project checksum. The catalogue reports a September 2026 view modification and an October 2022 row update. [Release provenance](../notes/audits/surveillance-audit-2013-2019.md#us-release-provenance)
